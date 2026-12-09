#!/usr/bin/env python3
"""Checks every JSON file in data/ (CLAUDE.md sections 10, 18, 19, 20 and 21).

Run it from anywhere:

    python3 tools/validate_data.py            # syntax, IDs and cross-references
    python3 tools/validate_data.py --assets   # also list art and audio files that are still missing
    python3 tools/validate_data.py --release  # like --assets, but a missing file is an error

It checks:
- every data/**/*.json file is valid, strict JSON (no comments, no trailing commas, no duplicate keys);
- every ID is unique across all chapters (items, clues, myths, suspects, inspections, rooms, hotspots,
  flashbacks, mini-games, hint objectives, conversations) and every line_id is unique everywhere;
- every reference points at something that exists: item, clue, myth, inspection, conversation,
  flashback, mini-game, room and speaker IDs, and every node a conversation can go to;
- the shape of each file (required keys, types, unknown keys, three hint tiers, detail circles...);
- the room scenes (scenes/rooms/chN/*.tscn): each Hotspot's IDs, items, clues, inspections,
  conversations, flashbacks, mini-games and door targets;
- flags that are checked somewhere but never set by anything (a warning: a dead end);
- chapter.json's finale and start_items, and the open_ending line key (Stage 11);
- data/achievements.json (Stage 6): unique IDs, text, store API names and each trigger (its flags,
  stat names and chapters), and the required text of data/ui/settings.json and title_screen.json;
- project.godot: the six autoloads registered as global singletons at res://src/autoload/<name>.gd, in
  order, with no class_name in their scripts, and run/main_scene set to a scene that exists.

Errors make the exit code 1. Warnings are printed but do not fail. Python 3.10+, standard library only.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
CHAPTERS = ["ch%d" % n for n in range(1, 6)]

LINE_SITUATIONS = {"default", "success", "wrong_item", "locked", "done", "sensed"}
FALLBACK_KEYS = {"item_with_item", "item_on_hotspot"}
EXPRESSIONS = {"neutral", "happy", "surprised", "thinking", "worried", "suspicious"}
SIDES = {"left", "right"}
BLIPS = {"itaios", "melo", "npc"}
END_NODE = "end"
NARRATOR = "narrator"
MAX_INSTRUCTIONS = 36  # characters that fit on a mini-game's top bar
MYTH_KINDS = {"myth", "history"}
INTERACTION_TYPES = ["EXAMINE", "PICKUP", "USE_TARGET", "TALK", "GAG_CLICKPOINT", "MELO_REACH", "INSPECT_ZOOM", "DOOR"]

DIALOGUE_TOP_KEYS = {"conversation_id", "start_node", "conditional_starts", "participants", "music",
                     "present_clue_targets", "wrong_clue_nodes", "nodes", "choices", "next_nodes",
                     "item_starts"}
# Notes for voice actors (Stage 7). Every kind of line may carry them; the game never shows them.
VOICE_NOTE_KEYS = {"pronunciation_notes", "direction"}
# open_inspection and open_minigame (Stage 10) open a close-up or a mini-game once the conversation closes;
# open_ending (Stage 11) opens THE END the same way.
DIALOGUE_LINE_KEYS = {"line_id", "speaker", "side", "expression", "text", "set_flag", "add_clue",
                      "add_myth_entry", "add_item", "remove_item", "open_inspection",
                      "open_minigame", "open_ending"} | VOICE_NOTE_KEYS
CHOICE_KEYS = {"label", "next_node", "required_flag", "hide_if_flag"}
START_KEYS = {"required_flag", "node"}
SIMPLE_LINE_KEYS = {"line_id", "speaker", "text"} | VOICE_NOTE_KEYS

# Required string keys of the game-wide text files (data/ui/) added in Stages 5 and 6.
UI_TEXT_KEYS = {
    "flashback.json": ["title", "help", "skip_button"],
    "minigames.json": ["help_button", "rotate_on", "rotate_off", "leave_button", "continue_button",
                       "progress", "all_done", "pipes_progress", "pipes_done", "rings_progress", "rings_done",
                       "ring_hover", "crest_progress", "crest_done", "crest_pick", "crest_place", "crest_info",
                       "vault_progress", "vault_done", "vault_pick", "vault_place", "vault_niche", "vault_ring",
                       "vault_center", "vault_info"],
    "the_end.json": ["heading", "return_button"],
    "chapter_complete.json": ["heading", "clues", "myths", "time", "next", "next_ready", "next_chapter",
                              "next_teaser", "keep_exploring", "play_again"],
    "settings.json": ["title", "sound_heading", "master_volume", "music_volume", "sfx_volume", "volume_value",
                      "reading_heading", "text_speed", "text_speed_slow", "text_speed_normal", "text_speed_instant",
                      "readable_font", "readable_off", "readable_on", "preview", "display_heading", "window_mode",
                      "window_windowed", "window_fullscreen", "integer_scale", "integer_scale_on",
                      "integer_scale_off", "title_button", "back_button"],
    "title_screen.json": ["title", "subtitle", "new_adventure", "continue", "profiles", "settings", "quit",
                          "last_adventure", "version", "profiles_title", "new_title", "slot_number", "empty_slot",
                          "damaged_slot", "chapter_line", "room_line", "play_button", "start_button",
                          "rename_button", "delete_button", "back_button", "name_title", "rename_title",
                          "name_placeholder", "default_name", "name_start_button", "name_save_button",
                          "cancel_button", "confirm_replace", "confirm_delete", "confirm_yes", "confirm_no",
                          "load_failed"],
}

# data/achievements.json (Stage 6, CLAUDE.md section 21). Must match src/autoload/AchievementManager.gd.
ACHIEVEMENTS_FILE = "achievements.json"
ACHIEVEMENT_KEYS = {"id", "name", "description", "icon", "hidden", "steam_api_name", "epic_id", "trigger"}
ACHIEVEMENT_STATS = {"hotspots_used", "hints_asked", "driada_sense_used", "mythic_magic_sensed",
                     "clues_presented_right", "inspections_completed", "minigames_solved"}
COUNT_KINDS = {"clues", "myths"}
TRIGGER_KEYS = {
    "flag": {"type", "when"},
    "stat": {"type", "stat", "at_least"},
    "count": {"type", "of", "chapter", "all", "at_least"},
}

TEXTURE_EXTENSIONS = [".png", ".webp"]
AUDIO_EXTENSIONS = [".ogg", ".wav", ".mp3"]


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, where: str, message: str) -> None:
        self.errors.append("%s: %s" % (where, message))

    def warn(self, where: str, message: str) -> None:
        self.warnings.append("%s: %s" % (where, message))


R = Report()


def rel(path: Path) -> str:
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return str(path)


# --- Loading --------------------------------------------------------------------

class DuplicateKey(ValueError):
    pass


def _no_duplicates(pairs: list[tuple[str, object]]) -> dict:
    result: dict = {}
    for key, value in pairs:
        if key in result:
            raise DuplicateKey("duplicate key %r" % key)
        result[key] = value
    return result


def _reject_constant(name: str) -> None:
    raise ValueError("%s is not valid JSON" % name)


def load_json(path: Path) -> object | None:
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError as exc:
        R.error(rel(path), "is not UTF-8 (%s)" % exc)
        return None
    if text.startswith("﻿"):
        R.warn(rel(path), "starts with a byte-order mark; save it as plain UTF-8")
        text = text[1:]
    try:
        return json.loads(text, object_pairs_hook=_no_duplicates, parse_constant=_reject_constant)
    except DuplicateKey as exc:
        R.error(rel(path), str(exc))
    except json.JSONDecodeError as exc:
        hint = ""
        if re.search(r",\s*[}\]]", text):
            hint = " (is there a trailing comma?)"
        elif "//" in text or "/*" in text:
            hint = " (JSON files cannot have comments)"
        R.error("%s line %d" % (rel(path), exc.lineno), "invalid JSON: %s%s" % (exc.msg, hint))
    except ValueError as exc:
        R.error(rel(path), str(exc))
    return None


# --- Small helpers ----------------------------------------------------------------

def is_text(value: object) -> bool:
    return isinstance(value, str) and value.strip() != ""


def as_list(value: object) -> list:
    """One string or a list of strings, as a list ("" and None give [])."""
    if value is None or value == "":
        return []
    if isinstance(value, list):
        return value
    return [value]


def conditions(value: object, where: str, key: str) -> list[str]:
    """A flag condition: one string or a list of strings (all must hold)."""
    if value is None or value == "":
        return []
    items = value if isinstance(value, list) else [value]
    result = []
    for item in items:
        if not isinstance(item, str):
            R.error(where, "%s must be a flag name, \"!flag\", or a list of them" % key)
            continue
        if item.strip():
            result.append(item.strip())
    return result


def flag_name(condition: str) -> str:
    return condition[1:].strip() if condition.startswith("!") else condition


def check_markup(text: str, where: str) -> None:
    opened = len(re.findall(r"\[greek(=[^\]]*)?\]", text))
    closed = text.count("[/greek]")
    if opened != closed:
        R.error(where, "[greek] and [/greek] do not match in: %s" % text[:60])
    for tag in ("b", "i", "u", "color"):
        opens = len(re.findall(r"\[%s(=[^\]]*)?\]" % tag, text))
        if opens != text.count("[/%s]" % tag):
            R.error(where, "[%s] and [/%s] do not match in: %s" % (tag, tag, text[:60]))


def check_pronunciation(notes: object, where: str, key: str = "pronunciation_notes") -> None:
    """Stage 7: {"Word": "how to say it"} for voice actors."""
    if notes is None:
        return
    if not isinstance(notes, dict) or not notes:
        R.error(where, "\"%s\" must be an object {\"Word\": \"WORD-said-like-this\"}" % key)
        return
    for word, sound in notes.items():
        if not is_text(sound):
            R.error(where, "%s '%s' must be text" % (key, word))


def check_keys(entry: dict, allowed: set[str], where: str, error: bool = False) -> None:
    for key in entry:
        if key not in allowed:
            message = "unknown key '%s' (allowed: %s)" % (key, ", ".join(sorted(allowed)))
            if error:
                R.error(where, message)
            else:
                R.warn(where, message)


# --- The index of everything --------------------------------------------------------

class Index:
    def __init__(self) -> None:
        self.ids: dict[str, dict[str, str]] = {}  # kind -> id -> where
        self.line_ids: dict[str, str] = {}
        self.speakers: set[str] = set()
        self.flags_set: dict[str, str] = {}
        self.flags_used: dict[str, str] = {}
        self.refs: list[tuple[str, str, str]] = []  # (kind, id, where)
        self.lines: list[tuple[dict, str, str]] = []  # (line, where, chapter)
        self.textures: list[tuple[str, str]] = []  # (res path, where)
        self.audio: list[tuple[str, str]] = []
        self.room_chapters: dict[str, str] = {}
        self.room_hotspots: dict[str, set[str]] = {}
        self.conversation_chapters: dict[str, str] = {}

    def define(self, kind: str, entry_id: object, where: str) -> bool:
        if not is_text(entry_id):
            R.error(where, "needs an \"id\" (text)")
            return False
        entry_id = str(entry_id)
        if not re.fullmatch(r"[a-z0-9_]+", entry_id):
            R.error(where, "ID '%s' must be lowercase snake_case" % entry_id)
        table = self.ids.setdefault(kind, {})
        if entry_id in table:
            R.error(where, "%s ID '%s' is already defined in %s" % (kind, entry_id, table[entry_id]))
            return False
        table[entry_id] = where
        return True

    def has(self, kind: str, entry_id: str) -> bool:
        return entry_id in self.ids.get(kind, {})

    def ref(self, kind: str, entry_id: object, where: str) -> None:
        if entry_id is None or entry_id == "":
            return
        if not isinstance(entry_id, str):
            R.error(where, "a %s ID must be text" % kind)
            return
        self.refs.append((kind, entry_id, where))

    def set_flag(self, name: object, where: str) -> None:
        if isinstance(name, str) and name.strip():
            self.flags_set.setdefault(name.strip(), where)

    def use_flags(self, conds: list[str], where: str) -> None:
        for condition in conds:
            self.flags_used.setdefault(flag_name(condition), where)

    def add_line(self, line: object, where: str, chapter: str, keys: set[str] = SIMPLE_LINE_KEYS) -> dict | None:
        if not isinstance(line, dict):
            R.error(where, "a line must be an object {\"line_id\", \"speaker\", \"text\"}")
            return None
        line_id = line.get("line_id")
        here = "%s [%s]" % (where, line_id) if isinstance(line_id, str) else where
        check_keys(line, keys, here, error=True)
        for key in ("line_id", "speaker", "text"):
            if not is_text(line.get(key)):
                R.error(here, "needs \"%s\" (text)" % key)
        if is_text(line_id):
            if line_id in self.line_ids:
                R.error(here, "line_id '%s' is already used in %s" % (line_id, self.line_ids[line_id]))
            else:
                self.line_ids[line_id] = where
            if chapter and not line_id.startswith(chapter + "_"):
                R.warn(here, "line_id '%s' should start with '%s_'" % (line_id, chapter))
            if chapter:
                self.audio.append(("res://audio/voice/%s/%s.ogg" % (chapter, line_id), here))
        if isinstance(line.get("text"), str):
            check_markup(line["text"], here)
        check_pronunciation(line.get("pronunciation_notes"), here)
        if "direction" in line and not is_text(line["direction"]):
            R.error(here, "\"direction\" must be text (an acting note for the voice actor)")
        self.lines.append((line, here, chapter))
        return line

    def add_beats(self, beats: object, where: str, chapter: str) -> int:
        """A list of beats; each beat is one line or a list of lines. Returns the beat count."""
        if not isinstance(beats, list):
            R.error(where, "must be a list of beats (a line, or a list of lines)")
            return 0
        count = 0
        for number, beat in enumerate(beats, 1):
            lines = beat if isinstance(beat, list) else [beat]
            if not lines:
                R.error("%s beat %d" % (where, number), "is empty")
                continue
            for line in lines:
                self.add_line(line, "%s beat %d" % (where, number), chapter)
            count += 1
        return count


I = Index()


def records(data: object, key: str, path: Path) -> list[dict]:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object { \"%s\": [...] }" % key)
        return []
    entries = data.get(key)
    if not isinstance(entries, list):
        R.error(where, "needs \"%s\": a list" % key)
        return []
    result = []
    for number, entry in enumerate(entries, 1):
        if not isinstance(entry, dict):
            R.error("%s %s entry %d" % (where, key, number), "must be an object")
            continue
        result.append(entry)
    return result


def entry_where(path: Path, kind: str, entry: dict, number: int = 0) -> str:
    entry_id = entry.get("id")
    return "%s (%s %s)" % (rel(path), kind, entry_id if isinstance(entry_id, str) else "#%d" % number)


# --- Chapter files ---------------------------------------------------------------

def load_items(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "items", path):
        where = entry_where(path, "item", entry)
        check_keys(entry, {"id", "name", "description", "icon"}, where)
        if not I.define("item", entry.get("id"), where):
            continue
        for key in ("name", "description"):
            if not is_text(entry.get(key)):
                R.error(where, "needs \"%s\" (text)" % key)
        icon = entry.get("icon") or entry["id"]
        I.textures.append(("res://art/items/%s.png" % icon, where))


def load_clues(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "clues", path):
        where = entry_where(path, "clue", entry)
        check_keys(entry, {"id", "name", "description", "summary", "icon"}, where)
        if not I.define("clue", entry.get("id"), where):
            continue
        for key in ("name", "description"):
            if not is_text(entry.get(key)):
                R.error(where, "needs \"%s\" (text)" % key)
            else:
                check_markup(entry[key], where)
        if "summary" in entry and not isinstance(entry["summary"], str):
            R.error(where, "\"summary\" must be text")
        icon = entry.get("icon") or entry["id"]
        I.textures.append(("res://art/items/%s.png" % icon, where))


def load_myths(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "myths", path):
        where = entry_where(path, "myth", entry)
        check_keys(entry, {"id", "title", "text", "kind"}, where)
        if not I.define("myth", entry.get("id"), where):
            continue
        for key in ("title", "text"):
            if not is_text(entry.get(key)):
                R.error(where, "needs \"%s\" (text)" % key)
            else:
                check_markup(entry[key], where)
        if entry.get("kind", "myth") not in MYTH_KINDS:
            R.error(where, "\"kind\" must be one of %s" % ", ".join(sorted(MYTH_KINDS)))


def load_suspects(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "suspects", path):
        where = entry_where(path, "suspect", entry)
        check_keys(entry, {"id", "name", "role", "alibi", "portrait", "appears_when", "notes"}, where)
        if not I.define("suspect", entry.get("id"), where):
            continue
        for key in ("name", "role", "alibi"):
            if not is_text(entry.get(key)):
                R.error(where, "needs \"%s\" (text)" % key)
        I.use_flags(conditions(entry.get("appears_when"), where, "appears_when"), where)
        portrait = entry.get("portrait") or entry["id"]
        I.textures.append(("res://art/portraits/%s/%s_neutral.png" % (portrait, portrait), where))
        notes = entry.get("notes", [])
        if not isinstance(notes, list):
            R.error(where, "\"notes\" must be a list")
            continue
        note_ids: set[str] = set()
        for number, note in enumerate(notes, 1):
            here = "%s note %d" % (where, number)
            if not isinstance(note, dict):
                R.error(here, "must be an object {\"id\", \"text\"}")
                continue
            check_keys(note, {"id", "text", "required_flag"}, here)
            note_id = note.get("id")
            if not is_text(note_id):
                R.error(here, "needs an \"id\" (text)")
            elif note_id in note_ids:
                R.error(here, "note ID '%s' is used twice in this suspect" % note_id)
            else:
                note_ids.add(note_id)
            if not is_text(note.get("text")):
                R.error(here, "needs \"text\"")
            else:
                check_markup(note["text"], here)
            I.use_flags(conditions(note.get("required_flag"), here, "required_flag"), here)


def load_inspections(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "inspections", path):
        where = entry_where(path, "inspection", entry)
        check_keys(entry, {"id", "title", "image", "sets_flag", "intro_lines", "complete_lines", "details"}, where)
        if not I.define("inspection", entry.get("id"), where):
            continue
        if not is_text(entry.get("title")):
            R.error(where, "needs \"title\" (text)")
        I.set_flag(entry.get("sets_flag"), where)
        I.textures.append((entry.get("image") or "res://art/backgrounds/insp_%s.png" % entry["id"], where))
        if I.add_beats(entry.get("intro_lines", []), where + " intro_lines", chapter) == 0:
            R.error(where, "needs at least one beat in \"intro_lines\"")
        I.add_beats(entry.get("complete_lines", []), where + " complete_lines", chapter)
        details = entry.get("details")
        if not isinstance(details, list) or not details:
            R.error(where, "needs \"details\": a list of hidden details")
            continue
        detail_ids: set[str] = set()
        for number, detail in enumerate(details, 1):
            here = "%s detail %d" % (where, number)
            if not isinstance(detail, dict):
                R.error(here, "must be an object")
                continue
            check_keys(detail, {"id", "label", "x", "y", "radius", "clue", "myth", "sets_flag", "lines"}, here, error=True)
            detail_id = detail.get("id")
            if not is_text(detail_id):
                R.error(here, "needs an \"id\" (text)")
            elif detail_id in detail_ids:
                R.error(here, "detail ID '%s' is used twice in this inspection" % detail_id)
            else:
                detail_ids.add(detail_id)
                here = "%s detail %s" % (where, detail_id)
            if not is_text(detail.get("label")):
                R.error(here, "needs \"label\" (text)")
            for key in ("x", "y"):
                value = detail.get(key)
                if not isinstance(value, (int, float)) or isinstance(value, bool) or not 0 <= value <= 1:
                    R.error(here, "\"%s\" must be a number from 0 to 1 (a fraction of the picture)" % key)
            radius = detail.get("radius")
            if not isinstance(radius, (int, float)) or isinstance(radius, bool) or not 0 < radius <= 0.5:
                R.error(here, "\"radius\" must be a number above 0 and at most 0.5")
            I.ref("clue", detail.get("clue"), here)
            I.ref("myth", detail.get("myth"), here)
            I.set_flag(detail.get("sets_flag"), here)
            I.add_beats(detail.get("lines", []), here + " lines", chapter)


def load_hints(path: Path, data: object, chapter: str) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    check_keys(data, {"objectives", "all_done", "driada_sense"}, where)
    for entry in records(data, "objectives", path):
        here = entry_where(path, "objective", entry)
        check_keys(entry, {"id", "available_when", "done_when", "tiers"}, here, error=True)
        I.define("hint objective", entry.get("id"), here)
        I.use_flags(conditions(entry.get("available_when"), here, "available_when"), here)
        done = conditions(entry.get("done_when"), here, "done_when")
        if not done:
            R.error(here, "needs \"done_when\" (a flag condition or a list of them)")
        I.use_flags(done, here)
        tiers = entry.get("tiers")
        if not isinstance(tiers, list) or len(tiers) != 3:
            R.error(here, "needs exactly three \"tiers\": a nudge, a myth clue and the next step")
            continue
        for number, tier in enumerate(tiers, 1):
            I.add_beats([tier], "%s tier %d" % (here, number), chapter)
    if "all_done" in data:
        I.add_beats(data["all_done"], where + " all_done", chapter)
    sense = data.get("driada_sense", {})
    if not isinstance(sense, dict):
        R.error(where, "\"driada_sense\" must be an object {\"magic\": [beats]}")
    elif "magic" in sense:
        I.add_beats(sense["magic"], where + " driada_sense.magic", chapter)


def load_combinations(path: Path, data: object, chapter: str) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    check_keys(data, {"combinations", "fallback_lines"}, where)
    for entry in records(data, "combinations", path):
        here = entry_where(path, "combination", entry)
        check_keys(entry, {"id", "items", "result", "consumes", "sets_flag", "lines"}, here)
        I.define("combination", entry.get("id"), here)
        pair = entry.get("items")
        if not isinstance(pair, list) or len(pair) != 2 or not all(is_text(x) for x in pair):
            R.error(here, "\"items\" must be a list of two item IDs")
            pair = []
        for item in pair:
            I.ref("item", item, here)
        I.ref("item", entry.get("result"), here)
        if not is_text(entry.get("result")):
            R.error(here, "needs \"result\" (an item ID)")
        for item in as_list(entry.get("consumes")):
            I.ref("item", item, here)
            if pair and item not in pair:
                R.error(here, "\"consumes\" names '%s', which is not one of its two items" % item)
        I.set_flag(entry.get("sets_flag"), here)
        I.add_beats(entry.get("lines", []), here + " lines", chapter)
    fallback = data.get("fallback_lines", {})
    if not isinstance(fallback, dict):
        R.error(where, "\"fallback_lines\" must be an object")
        return
    for key, beats in fallback.items():
        if key not in FALLBACK_KEYS:
            R.warn(where, "unknown fallback_lines key '%s'" % key)
        I.add_beats(beats, "%s fallback_lines.%s" % (where, key), chapter)


def load_rooms(path: Path, data: object, chapter: str) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    check_keys(data, {"start_room", "rooms"}, where)
    if "start_room" in data:
        I.ref("room", data["start_room"], where + " start_room")
    for entry in records(data, "rooms", path):
        here = entry_where(path, "room", entry)
        check_keys(entry, {"id", "name", "region", "map_position", "unlocked_at_start", "hotspots"}, here)
        if not I.define("room", entry.get("id"), here):
            continue
        room_id = entry["id"]
        I.room_chapters[room_id] = chapter
        I.room_hotspots[room_id] = set()
        if not is_text(entry.get("name")):
            R.error(here, "needs \"name\" (text)")
        if entry.get("region", "athens") not in ("athens", "olympus"):
            R.error(here, "\"region\" must be athens or olympus")
        position = entry.get("map_position")
        if not (isinstance(position, list) and len(position) == 2
                and all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in position)
                and 0 <= position[0] <= 480 and 0 <= position[1] <= 270):
            R.error(here, "\"map_position\" must be [x, y] inside the 480x270 map")
        scene = ROOT / "scenes" / "rooms" / chapter / ("%s.tscn" % room_id)
        if not scene.exists():
            R.error(here, "has no scene at %s" % rel(scene))
        I.textures.append(("res://art/backgrounds/bg_%s.png" % room_id, here))
        for number, hotspot in enumerate(entry.get("hotspots", []), 1):
            spot = "%s hotspot %d" % (here, number)
            if not isinstance(hotspot, dict):
                R.error(spot, "must be an object")
                continue
            check_keys(hotspot, {"id", "name", "sfx", "lines"}, spot)
            if not I.define("hotspot", hotspot.get("id"), spot):
                continue
            spot = "%s (hotspot %s)" % (rel(path), hotspot["id"])
            I.room_hotspots[room_id].add(hotspot["id"])
            if is_text(hotspot.get("sfx")):
                I.audio.append(("res://audio/sfx/%s.ogg" % hotspot["sfx"], spot))
            lines = hotspot.get("lines", {})
            if not isinstance(lines, dict):
                R.error(spot, "\"lines\" must be an object {\"default\": [beats], ...}")
                continue
            for situation, beats in lines.items():
                if situation not in LINE_SITUATIONS:
                    R.error(spot, "unknown line situation '%s' (allowed: %s)" % (situation, ", ".join(sorted(LINE_SITUATIONS))))
                I.add_beats(beats, "%s lines.%s" % (spot, situation), chapter)


def load_flashbacks(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "flashbacks", path):
        where = entry_where(path, "flashback", entry)
        check_keys(entry, {"id", "title", "sets_flag", "myth", "panels"}, where, error=True)
        if not I.define("flashback", entry.get("id"), where):
            continue
        if not is_text(entry.get("title")):
            R.error(where, "needs \"title\" (text)")
        I.set_flag(entry.get("sets_flag"), where)
        I.ref("myth", entry.get("myth"), where)
        panels = entry.get("panels")
        if not isinstance(panels, list) or not panels:
            R.error(where, "needs \"panels\": a list of {\"image\"?, \"lines\"}")
            continue
        if len(panels) != 3:
            R.warn(where, "has %d panels; storybook flashbacks are designed for 3" % len(panels))
        for number, panel in enumerate(panels, 1):
            here = "%s panel %d" % (where, number)
            if not isinstance(panel, dict):
                R.error(here, "must be an object {\"image\"?, \"lines\"}")
                continue
            check_keys(panel, {"image", "lines"}, here, error=True)
            if I.add_beats(panel.get("lines", []), here + " lines", chapter) == 0:
                R.error(here, "needs at least one caption line")
            image = panel.get("image") or "res://art/backgrounds/fb_%s_%d.png" % (entry["id"], number)
            I.textures.append((image, here))


def load_minigames(path: Path, data: object, chapter: str) -> None:
    for entry in records(data, "minigames", path):
        where = entry_where(path, "mini-game", entry)
        check_keys(entry, {"id", "scene", "title", "instructions", "image", "sets_flag", "consumes_item",
                           "gives_clue", "gives_myth", "follow_up_conversation", "settings", "lines"}, where, error=True)
        if not I.define("minigame", entry.get("id"), where):
            continue
        scene = entry.get("scene")
        if not is_text(scene):
            R.error(where, "needs \"scene\": a scene name in scenes/minigames/ (without .tscn)")
        else:
            scene_path = ROOT / "scenes" / "minigames" / ("%s.tscn" % scene)
            script_path = ROOT / "src" / "minigames" / ("%s.gd" % scene)
            if not scene_path.exists():
                R.error(where, "scene %s does not exist" % rel(scene_path))
            if not script_path.exists():
                R.warn(where, "no script at %s (mini-game scripts live in src/minigames/)" % rel(script_path))
        if not is_text(entry.get("title")):
            R.error(where, "needs \"title\" (text)")
        instructions = entry.get("instructions", "")
        if not isinstance(instructions, str):
            R.error(where, "\"instructions\" must be text")
        elif len(instructions) > MAX_INSTRUCTIONS:
            R.warn(where, "\"instructions\" has %d characters; about %d fit on the top bar" % (len(instructions), MAX_INSTRUCTIONS))
        I.set_flag(entry.get("sets_flag"), where)
        I.ref("item", entry.get("consumes_item"), where)
        I.ref("clue", entry.get("gives_clue"), where)
        I.ref("myth", entry.get("gives_myth"), where)
        I.ref("conversation", entry.get("follow_up_conversation"), where)
        if "settings" in entry and not isinstance(entry["settings"], dict):
            R.error(where, "\"settings\" must be an object")
        lines = entry.get("lines", {})
        if not isinstance(lines, dict):
            R.error(where, "\"lines\" must be an object {\"intro\": [beats], ...}")
            continue
        for situation, beats in lines.items():
            I.add_beats(beats, "%s lines.%s" % (where, situation), chapter)


def load_chapter(path: Path, data: object, chapter: str) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    check_keys(data, {"id", "number", "title", "complete_flag", "first_room", "next_title", "pronunciation_guide",
                      "finale", "start_items"}, where, error=True)
    check_pronunciation(data.get("pronunciation_guide"), where, "pronunciation_guide")
    # Stage 8: the room the chapter starts in (the previous chapter's banner leads there).
    first_room = data.get("first_room")
    if first_room is not None:
        if not is_text(first_room):
            R.error(where, "\"first_room\" must be a room ID (text)")
        else:
            I.ref("room", first_room, where + " first_room")
            if first_room in I.room_chapters and I.room_chapters[first_room] != chapter:
                R.error(where, "\"first_room\" '%s' belongs to %s, not %s" % (first_room, I.room_chapters[first_room], chapter))
    # Stage 9: the next chapter's name, shown on the banner until that chapter is built.
    if "next_title" in data and not is_text(data.get("next_title")):
        R.error(where, "\"next_title\" must be text")
    # Stage 11: the last chapter shows THE END instead of the banner, and items that come along.
    if "finale" in data:
        if not isinstance(data["finale"], bool):
            R.error(where, "\"finale\" must be true or false")
        elif data["finale"] and chapter != CHAPTERS[-1]:
            R.warn(where, "\"finale\": true in %s, but %s is the last chapter" % (chapter, CHAPTERS[-1]))
    start_items = data.get("start_items", [])
    if not isinstance(start_items, list):
        R.error(where, "\"start_items\" must be a list of item IDs")
    else:
        for item in start_items:
            I.ref("item", item, where + " start_items")
    if data.get("id") != chapter:
        R.error(where, "\"id\" must be '%s'" % chapter)
    if data.get("number") != int(chapter[2:]):
        R.error(where, "\"number\" must be %s" % chapter[2:])
    if not is_text(data.get("title")):
        R.error(where, "needs \"title\" (text)")
    if not is_text(data.get("complete_flag")):
        R.error(where, "needs \"complete_flag\"")
    else:
        I.use_flags([data["complete_flag"]], where)


# --- Conversations ---------------------------------------------------------------

def load_dialogue(path: Path, data: object, chapter: str) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    check_keys(data, DIALOGUE_TOP_KEYS, where, error=True)
    conversation_id = data.get("conversation_id")
    if conversation_id != path.stem:
        R.error(where, "\"conversation_id\" must equal the file name ('%s')" % path.stem)
    if not I.define("conversation", path.stem, where):
        return
    I.conversation_chapters[path.stem] = chapter
    nodes = data.get("nodes")
    if not isinstance(nodes, dict) or not nodes:
        R.error(where, "needs \"nodes\": {\"node_id\": [lines]}")
        return
    node_ids = set(nodes)

    def node_ref(node: object, here: str, allow_end: bool = True) -> None:
        if not isinstance(node, str) or not node:
            R.error(here, "must name a node")
        elif node == END_NODE and allow_end:
            return
        elif node not in node_ids:
            R.error(here, "goes to node '%s', which is not in \"nodes\"" % node)

    node_ref(data.get("start_node", "start"), where + " start_node", allow_end=False)
    starts = data.get("conditional_starts", [])
    if not isinstance(starts, list):
        R.error(where, "\"conditional_starts\" must be a list")
        starts = []
    for number, start in enumerate(starts, 1):
        here = "%s conditional_starts %d" % (where, number)
        if not isinstance(start, dict):
            R.error(here, "must be an object {\"required_flag\", \"node\"}")
            continue
        check_keys(start, START_KEYS, here, error=True)
        conds = conditions(start.get("required_flag"), here, "required_flag")
        if not conds:
            R.error(here, "needs \"required_flag\"")
        I.use_flags(conds, here)
        node_ref(start.get("node"), here, allow_end=False)
    participants = data.get("participants", {})
    if not isinstance(participants, dict):
        R.error(where, "\"participants\" must be {\"left\": speaker, \"right\": speaker}")
    else:
        for side, speaker in participants.items():
            if side not in SIDES:
                R.error(where, "participants: unknown side '%s'" % side)
            I.ref("speaker", speaker, where + " participants")
    if is_text(data.get("music")):
        I.audio.append((data["music"], where + " music"))

    for node_id, lines in nodes.items():
        here = "%s node %s" % (where, node_id)
        if not isinstance(lines, list):
            R.error(here, "must be a list of lines")
            continue
        for line in lines:
            line = I.add_line(line, here, chapter, DIALOGUE_LINE_KEYS)
            if line is None:
                continue
            line_here = "%s [%s]" % (here, line.get("line_id"))
            I.ref("speaker", line.get("speaker"), line_here)
            if "side" in line and line["side"] not in SIDES:
                R.error(line_here, "\"side\" must be left or right")
            expression = line.get("expression", "neutral")
            if expression not in EXPRESSIONS:
                R.error(line_here, "expression '%s' must be one of %s" % (expression, ", ".join(sorted(EXPRESSIONS))))
            elif isinstance(line.get("speaker"), str):
                speaker = line["speaker"]
                # The game shows the neutral face when an expression is not drawn (Stage 12).
                path = "res://art/portraits/%s/%s_%s.png" % (speaker, speaker, expression)
                neutral = "res://art/portraits/%s/%s_neutral.png" % (speaker, speaker)
                if not asset_exists(path, TEXTURE_EXTENSIONS) and asset_exists(neutral, TEXTURE_EXTENSIONS):
                    path = neutral
                I.textures.append((path, line_here))
            for flag in as_list(line.get("set_flag")):
                I.set_flag(flag, line_here)
            for clue in as_list(line.get("add_clue")):
                I.ref("clue", clue, line_here)
            for myth in as_list(line.get("add_myth_entry")):
                I.ref("myth", myth, line_here)
            for item in as_list(line.get("add_item")) + as_list(line.get("remove_item")):
                I.ref("item", item, line_here)
            for key, kind in (("open_inspection", "inspection"), ("open_minigame", "minigame")):
                if key in line:
                    if not is_text(line[key]):
                        R.error(line_here, "\"%s\" must be a %s ID (text)" % (key, kind))
                    else:
                        I.ref(kind, line[key], line_here)
            if "open_ending" in line and not isinstance(line["open_ending"], bool):
                R.error(line_here, "\"open_ending\" must be true or false")

    choices = data.get("choices", {})
    if not isinstance(choices, dict):
        R.error(where, "\"choices\" must be {\"node_id\": [choices]}")
        choices = {}
    for node_id, menu in choices.items():
        here = "%s choices.%s" % (where, node_id)
        node_ref(node_id, here, allow_end=False)
        if not isinstance(menu, list) or not menu:
            R.error(here, "must be a non-empty list of choices")
            continue
        always = 0
        menu_conditions: list[tuple[list[str], list[str]]] = []
        for number, choice in enumerate(menu, 1):
            choice_here = "%s choice %d" % (here, number)
            if not isinstance(choice, dict):
                R.error(choice_here, "must be an object {\"label\", \"next_node\"}")
                continue
            check_keys(choice, CHOICE_KEYS, choice_here, error=True)
            if not is_text(choice.get("label")):
                R.error(choice_here, "needs \"label\" (text)")
            node_ref(choice.get("next_node"), choice_here)
            shown = conditions(choice.get("required_flag"), choice_here, "required_flag")
            hidden = conditions(choice.get("hide_if_flag"), choice_here, "hide_if_flag")
            I.use_flags(shown + hidden, choice_here)
            menu_conditions.append((shown, hidden))
            if not shown and not hidden:
                always += 1
        if always > 4:
            R.error(here, "always shows %d choices; the box fits 4" % always)
        elif len(menu) > 4:
            most = most_visible(menu_conditions)
            if most > 4:
                R.warn(here, "can show %d choices at once; the box fits 4" % most)

    next_nodes = data.get("next_nodes", {})
    if not isinstance(next_nodes, dict):
        R.error(where, "\"next_nodes\" must be {\"node_id\": \"node_id\"}")
        next_nodes = {}
    for node_id, target in next_nodes.items():
        here = "%s next_nodes.%s" % (where, node_id)
        node_ref(node_id, here, allow_end=False)
        node_ref(target, here)

    targets = data.get("present_clue_targets", {})
    if not isinstance(targets, dict):
        R.error(where, "\"present_clue_targets\" must be {\"clue_id\": \"node_id\"}")
        targets = {}
    target_nodes: list[str] = []
    for clue_id, target in targets.items():
        here = "%s present_clue_targets.%s" % (where, clue_id)
        I.ref("clue", clue_id, here)
        if isinstance(target, list):  # Stage 7: [{"required_flag"?, "node"}], the first that holds
            if not target:
                R.error(here, "must name a node, or list at least one {\"required_flag\"?, \"node\"}")
            for number, option in enumerate(target, 1):
                option_here = "%s entry %d" % (here, number)
                if not isinstance(option, dict):
                    R.error(option_here, "must be an object {\"required_flag\"?, \"node\"}")
                    continue
                check_keys(option, START_KEYS, option_here, error=True)
                I.use_flags(conditions(option.get("required_flag"), option_here, "required_flag"), option_here)
                node_ref(option.get("node"), option_here, allow_end=False)
                if isinstance(option.get("node"), str):
                    target_nodes.append(option["node"])
        else:
            node_ref(target, here, allow_end=False)
            if isinstance(target, str):
                target_nodes.append(target)
    item_starts = data.get("item_starts", {})
    if not isinstance(item_starts, dict):
        R.error(where, "\"item_starts\" must be {\"item_id\": \"node_id\"}")
        item_starts = {}
    for item_id, node in item_starts.items():
        here = "%s item_starts.%s" % (where, item_id)
        I.ref("item", item_id, here)
        node_ref(node, here, allow_end=False)
    wrong = data.get("wrong_clue_nodes", [])
    if targets and (not isinstance(wrong, list) or not wrong):
        R.error(where, "has present_clue_targets, so it needs \"wrong_clue_nodes\" (a list of node IDs)")
    elif isinstance(wrong, list):
        for node in wrong:
            node_ref(node, where + " wrong_clue_nodes", allow_end=False)

    # Nodes nothing can reach are probably a typo.
    reachable = {data.get("start_node", "start")}
    reachable.update(s.get("node") for s in starts if isinstance(s, dict))
    reachable.update(target_nodes)
    reachable.update(n for n in item_starts.values() if isinstance(n, str))
    reachable.update(n for n in (wrong if isinstance(wrong, list) else []) if isinstance(n, str))
    for menu in choices.values():
        if isinstance(menu, list):
            reachable.update(c.get("next_node") for c in menu if isinstance(c, dict))
    reachable.update(t for t in next_nodes.values() if isinstance(t, str))
    for node_id in node_ids - reachable:
        R.warn(where, "node '%s' can never be reached" % node_id)


def most_visible(menu: list[tuple[list[str], list[str]]]) -> int:
    """The most choices a menu can show at once, trying every on/off mix of its flags."""
    flags = sorted({flag_name(c) for shown, hidden in menu for c in shown + hidden})
    if len(flags) > 12:
        return len(menu)

    def holds(condition: str, state: dict[str, bool]) -> bool:
        value = state[flag_name(condition)]
        return not value if condition.startswith("!") else value

    most = 0
    for mask in range(1 << len(flags)):
        state = {flag: bool(mask >> bit & 1) for bit, flag in enumerate(flags)}
        visible = sum(1 for shown, hidden in menu
                      if all(holds(c, state) for c in shown) and not (hidden and all(holds(c, state) for c in hidden)))
        most = max(most, visible)
    return most


# --- Game-wide files -------------------------------------------------------------

def load_ui(path: Path, data: object) -> None:
    where = rel(path)
    if not isinstance(data, dict):
        R.error(where, "must be an object")
        return
    if path.name == "speakers.json":
        for speaker_id, speaker in data.items():
            here = "%s (speaker %s)" % (where, speaker_id)
            if not re.fullmatch(r"[a-z0-9_]+", speaker_id):
                R.error(here, "speaker IDs are lowercase snake_case")
            if not isinstance(speaker, dict):
                R.error(here, "must be an object {\"name\", \"blip\"}")
                continue
            check_keys(speaker, {"name", "blip", "blip_pitch"}, here, error=True)
            if not is_text(speaker.get("name")):
                R.error(here, "needs \"name\" (text)")
            if speaker.get("blip", "npc") not in BLIPS:
                R.error(here, "\"blip\" must be one of %s" % ", ".join(sorted(BLIPS)))
            pitch = speaker.get("blip_pitch", 1.0)
            if not isinstance(pitch, (int, float)) or isinstance(pitch, bool) or pitch <= 0:
                R.error(here, "\"blip_pitch\" must be a number above 0")
            I.speakers.add(speaker_id)
        return
    for key in UI_TEXT_KEYS.get(path.name, []):
        if not isinstance(data.get(key), str):
            R.error(where, "needs \"%s\" (text)" % key)

    def walk(value: object, here: str) -> None:
        if isinstance(value, dict):
            for key, inner in value.items():
                walk(inner, "%s.%s" % (here, key))
        elif not isinstance(value, str):
            R.error(here, "interface text must be text (or an object of texts)")

    walk(data, where)


# --- Achievements ------------------------------------------------------------------

def load_achievements(path: Path, data: object) -> None:
    where = rel(path)
    if not isinstance(data, dict) or not isinstance(data.get("achievements"), list):
        R.error(where, "must be an object with an \"achievements\" list")
        return
    check_keys(data, {"achievements"}, where, error=True)
    api_names: dict[str, str] = {}
    for number, entry in enumerate(data["achievements"], 1):
        if not isinstance(entry, dict):
            R.error("%s (achievement #%d)" % (where, number), "must be an object")
            continue
        here = entry_where(path, "achievement", entry, number)
        if not I.define("achievement", entry.get("id"), here):
            continue
        achievement_id = entry["id"]
        check_keys(entry, ACHIEVEMENT_KEYS, here, error=True)
        for key in ("name", "description"):
            if not is_text(entry.get(key)):
                R.error(here, "needs \"%s\" (text)" % key)
            else:
                check_markup(entry[key], here)
        if "hidden" in entry and not isinstance(entry["hidden"], bool):
            R.error(here, "\"hidden\" must be true or false")
        icon = entry.get("icon", "")
        if not isinstance(icon, str):
            R.error(here, "\"icon\" must be a file name in art/ui/ without .png")
        else:
            I.textures.append(("res://art/ui/%s.png" % (icon or "ui_ach_" + achievement_id), here))
        steam_name = entry.get("steam_api_name", "ACH_" + achievement_id.upper())
        if not isinstance(steam_name, str) or not re.fullmatch(r"[A-Z0-9_]+", steam_name):
            R.error(here, "\"steam_api_name\" must be UPPER_CASE letters, digits and _ (Steam's API name)")
        elif steam_name in api_names:
            R.error(here, "Steam API name '%s' is already used by %s" % (steam_name, api_names[steam_name]))
        else:
            api_names[steam_name] = here
        if "epic_id" in entry and not is_text(entry["epic_id"]):
            R.error(here, "\"epic_id\" must be text")
        check_achievement_trigger(entry.get("trigger"), here)


def check_achievement_trigger(trigger: object, here: str) -> None:
    if not isinstance(trigger, dict):
        R.error(here, "needs a \"trigger\" object")
        return
    kind = trigger.get("type")
    if kind not in TRIGGER_KEYS:
        R.error(here, "the trigger \"type\" must be one of %s" % ", ".join(sorted(TRIGGER_KEYS)))
        return
    check_keys(trigger, TRIGGER_KEYS[kind], here + " trigger", error=True)
    at_least = trigger.get("at_least", 1)
    if not isinstance(at_least, int) or isinstance(at_least, bool) or at_least < 1:
        R.error(here, "\"at_least\" must be a whole number, 1 or more")
    if kind == "flag":
        conds = conditions(trigger.get("when"), here, "when")
        if not conds:
            R.error(here, "a flag trigger needs \"when\" (a flag condition or a list of them)")
        I.use_flags(conds, here)
    elif kind == "stat":
        if trigger.get("stat") not in ACHIEVEMENT_STATS:
            R.error(here, "\"stat\" must be one of %s" % ", ".join(sorted(ACHIEVEMENT_STATS)))
    else:
        of = trigger.get("of")
        if of not in COUNT_KINDS:
            R.error(here, "\"of\" must be one of %s" % ", ".join(sorted(COUNT_KINDS)))
            return
        chapter = trigger.get("chapter", "")
        if chapter != "" and chapter not in CHAPTERS:
            R.error(here, "\"chapter\" must be a chapter ID such as \"ch1\"")
            return
        if "all" in trigger and not isinstance(trigger["all"], bool):
            R.error(here, "\"all\" must be true or false")
        if trigger.get("all") is True and chapter == "":
            R.error(here, "\"all\": true needs a \"chapter\"")
        if chapter and not (DATA / chapter / ("%s.json" % of)).exists():
            R.error(here, "counts %s of %s, but data/%s/%s.json does not exist" % (of, chapter, chapter, of))


# --- Project settings --------------------------------------------------------------

PROJECT_FILE = ROOT / "project.godot"
# The global singletons, in the order Godot must load them (CLAUDE.md section 4, src/autoload/README.md).
# Each one's script is src/autoload/<name>.gd.
AUTOLOADS = ["GameState", "AudioManager", "SaveManager", "DialogueManager", "AchievementManager", "SceneRouter"]
MAIN_SCENE = "res://scenes/ui/TitleScreen.tscn"


def read_project_settings(path: Path) -> dict[str, dict[str, str]]:
    """The key=value lines of project.godot, by section. Values stay raw text (quotes included)."""
    sections: dict[str, dict[str, str]] = {}
    current = ""
    for raw in path.read_text(encoding="utf-8").splitlines():
        header = re.match(r"\[([^\]]+)\]\s*$", raw)
        if header:
            current = header.group(1)
            sections.setdefault(current, {})
            continue
        match = re.match(r"([A-Za-z0-9_/.]+)=(.*)$", raw)
        if match:
            sections.setdefault(current, {})[match.group(1)] = match.group(2)
    return sections


def check_project_settings() -> None:
    """project.godot registers every autoload and sets the main scene (CLAUDE.md sections 0, 3 and 4).

    Without the autoloads, Godot cannot compile any script that names one, and the Output panel fills
    with hundreds of 'Identifier "AudioManager" not declared in the current scope' parse errors.
    """
    where = rel(PROJECT_FILE)
    if not PROJECT_FILE.exists():
        R.error(where, "is missing: open the folder that holds the repository's project.godot in Godot")
        return
    sections = read_project_settings(PROJECT_FILE)

    autoloads = sections.get("autoload")
    if autoloads is None:
        R.error(where, "has no [autoload] section, so none of %s is registered and every script that "
                       "uses one fails with 'Identifier ... not declared in the current scope'" % ", ".join(AUTOLOADS))
        autoloads = {}
    for name in AUTOLOADS:
        expected = '"*res://src/autoload/%s.gd"' % name
        value = autoloads.get(name)
        if value is None:
            if "autoload" in sections:
                R.error(where, "autoload %s is not registered, so every script that uses it fails with "
                               "'Identifier \"%s\" not declared in the current scope'" % (name, name))
        elif value != expected:
            hint = ""
            if not value.startswith('"*'):
                hint = (" (without the '*' it is not a global variable: tick its Global Variable box in"
                        " Project Settings > Globals > Autoload)")
            elif "uid://" in value:
                hint = " (Godot 4.3, the minimum version, has no script UIDs, so it needs the res:// path)"
            R.error(where, "autoload %s is %s, but must be %s%s" % (name, value, expected, hint))
        if not (ROOT / "src" / "autoload" / ("%s.gd" % name)).exists():
            R.error(where, "autoload %s needs src/autoload/%s.gd, which does not exist" % (name, name))
    registered = [name for name in autoloads if name in AUTOLOADS]
    if set(registered) == set(AUTOLOADS) and registered != AUTOLOADS:
        R.error(where, "the autoloads are in the order %s, but must be %s" % (", ".join(registered), ", ".join(AUTOLOADS)))
    for name in autoloads:
        if name not in AUTOLOADS:
            R.warn(where, "autoload %s is not one of the game's singletons (CLAUDE.md section 4)" % name)
    for script in sorted((ROOT / "src" / "autoload").glob("*.gd")):
        if script.stem not in AUTOLOADS:
            R.warn(rel(script), "is in src/autoload/, but is not one of the game's singletons (CLAUDE.md section 4)")
        elif re.search(r"^class_name\b", script.read_text(encoding="utf-8"), re.M):
            R.error(rel(script), "an autoload must not declare class_name: it clashes with the autoload's name")

    main_scene = sections.get("application", {}).get("run/main_scene", "")
    scene_path = main_scene[1:-1] if main_scene.startswith('"') and main_scene.endswith('"') else main_scene
    if scene_path.startswith("uid://"):
        owners = [s for s in sorted((ROOT / "scenes").rglob("*.tscn"))
                  if 'uid="%s"' % scene_path in s.read_text(encoding="utf-8").split("\n", 1)[0]]
        scene_path = "res://" + rel(owners[0]) if owners else ""
        if not owners:
            R.error(where, "run/main_scene is %s, which no scene in scenes/ has, so F5 cannot start the game" % main_scene)
            return
    if scene_path == "":
        R.error(where, "run/main_scene is not set, so F5 asks for a main scene (it should be %s)" % MAIN_SCENE)
    elif not (ROOT / scene_path[len("res://"):]).exists():
        R.error(where, "run/main_scene is %s, which does not exist (it should be %s)" % (scene_path, MAIN_SCENE))
    elif scene_path != MAIN_SCENE:
        R.warn(where, "run/main_scene is %s; the game starts on the title screen, %s" % (scene_path, MAIN_SCENE))


# --- Room scenes -------------------------------------------------------------------

def parse_tscn_nodes(path: Path) -> list[dict]:
    """Every [node] block of a .tscn file: its header attributes and its properties (raw text)."""
    nodes = []
    current: dict | None = None
    for raw in path.read_text(encoding="utf-8").splitlines():
        if raw.startswith("["):
            current = None
            match = re.match(r"\[node (.*)\]$", raw)
            if match:
                header = dict(re.findall(r'(\w+)=("[^"]*"|\S+)', match.group(1)))
                current = {"header": {k: v.strip('"') for k, v in header.items()}, "props": {}}
                nodes.append(current)
            continue
        if current is not None:
            match = re.match(r"(\w+) = (.*)$", raw)
            if match:
                current["props"][match.group(1)] = match.group(2)
    return nodes


def tscn_string(props: dict, key: str) -> str:
    value = props.get(key, "")
    return value[1:-1] if value.startswith('"') and value.endswith('"') else ""


def check_room_scenes() -> None:
    for chapter in CHAPTERS:
        folder = ROOT / "scenes" / "rooms" / chapter
        if not folder.is_dir():
            continue
        for scene in sorted(folder.glob("*.tscn")):
            where = rel(scene)
            nodes = parse_tscn_nodes(scene)
            text = scene.read_text(encoding="utf-8")
            hotspot_script = re.search(r'\[ext_resource type="Script" path="res://src/core/Hotspot.gd" id="([^"]+)"\]', text)
            npc_script = re.search(r'\[ext_resource type="Script" path="res://src/core/Npc.gd" id="([^"]+)"\]', text)
            prop_script = re.search(r'\[ext_resource type="Script" path="res://src/core/ArtProp.gd" id="([^"]+)"\]', text)
            room_id = tscn_string(nodes[0]["props"], "room_id") if nodes else ""
            if nodes:  # Stage 7: a conversation that starts by itself on arrival
                root = nodes[0]["props"]
                I.ref("conversation", tscn_string(root, "arrival_conversation_id"), where + " arrival_conversation_id")
                I.use_flags(conditions(tscn_string(root, "arrival_condition"), where, "arrival_condition"), where)
            if npc_script is not None:
                npc_ref = 'ExtResource("%s")' % npc_script.group(1)
                for node in nodes:
                    if node["props"].get("script") == npc_ref:
                        here = "%s (Npc %s)" % (where, node["header"].get("name", "?"))
                        I.ref("speaker", tscn_string(node["props"], "npc_id"), here)
                        npc = tscn_string(node["props"], "npc_id")
                        if npc:
                            I.textures.append(("res://art/characters/%s/%s_idle.png" % (npc, npc), here))
                        I.use_flags(conditions(tscn_string(node["props"], "hide_when_flag"), here, "hide_when_flag"), here)
            if prop_script is not None:  # Stage 12: painted props over the room's art
                prop_ref = 'ExtResource("%s")' % prop_script.group(1)
                for node in nodes:
                    if node["props"].get("script") == prop_ref:
                        here = "%s (ArtProp %s)" % (where, node["header"].get("name", "?"))
                        picture = tscn_string(node["props"], "texture_path")
                        if not picture.startswith("res://art/"):
                            R.error(here, "texture_path must be a picture in res://art/")
                        else:
                            I.textures.append((picture, here))
                        I.use_flags(conditions(tscn_string(node["props"], "show_when_flag"), here, "show_when_flag"), here)
            if room_id != scene.stem:
                R.error(where, "room_id must equal the file name ('%s')" % scene.stem)
            if not I.has("room", scene.stem):
                R.error(where, "room '%s' is not in data/%s/rooms.json" % (scene.stem, chapter))
            if hotspot_script is None:
                continue
            script_ref = 'ExtResource("%s")' % hotspot_script.group(1)
            seen: set[str] = set()
            for node in nodes:
                props = node["props"]
                if props.get("script") != script_ref:
                    continue
                name = node["header"].get("name", "?")
                hotspot_id = tscn_string(props, "hotspot_id")
                here = "%s (Hotspot %s)" % (where, name)
                if not hotspot_id:
                    R.error(here, "has no hotspot_id")
                    continue
                here = "%s (hotspot %s)" % (where, hotspot_id)
                seen.add(hotspot_id)
                if hotspot_id not in I.room_hotspots.get(scene.stem, set()):
                    R.error(here, "is not listed under room '%s' in rooms.json" % scene.stem)
                kind = INTERACTION_TYPES[int(props.get("interaction_type", "0"))]
                I.ref("item", tscn_string(props, "gives_item_id"), here)
                I.ref("item", tscn_string(props, "required_item_id"), here)
                I.ref("clue", tscn_string(props, "gives_clue_id"), here)
                I.ref("clue", tscn_string(props, "sensed_clue_id"), here)
                I.ref("myth", tscn_string(props, "gives_myth_id"), here)
                I.set_flag(tscn_string(props, "sensed_flag"), here)
                I.ref("inspection", tscn_string(props, "inspection_id"), here)
                I.ref("conversation", tscn_string(props, "conversation_id"), here)
                I.ref("flashback", tscn_string(props, "flashback_id"), here)
                I.ref("minigame", tscn_string(props, "minigame_id"), here)
                I.set_flag(tscn_string(props, "sets_flag"), here)
                I.set_flag(tscn_string(props, "magic_sensed_flag"), here)
                for key in ("required_flag", "hide_when_flag", "show_when_flag"):
                    I.use_flags(conditions(tscn_string(props, key), here, key), here)
                if kind == "DOOR":
                    target = tscn_string(props, "target_room_id")
                    if not target:
                        R.error(here, "is a DOOR without a target_room_id")
                    I.ref("room", target, here)
                if kind == "INSPECT_ZOOM" and not tscn_string(props, "inspection_id"):
                    R.warn(here, "is INSPECT_ZOOM without an inspection_id (it acts like EXAMINE)")
                if kind in ("TALK", "EXAMINE") and tscn_string(props, "conversation_id") and tscn_string(props, "sets_flag"):
                    R.warn(here, "a TALK hotspot sets its flag before the conversation starts; "
                                 "set the flag in the conversation if conditional_starts depend on it")
            for hotspot_id in sorted(I.room_hotspots.get(scene.stem, set()) - seen):
                R.warn(where, "rooms.json lists hotspot '%s', but this scene has no Hotspot with that ID" % hotspot_id)


# --- Assets ------------------------------------------------------------------------

def asset_exists(res_path: str, extensions: list[str]) -> bool:
    if not res_path.startswith("res://"):
        return False
    path = ROOT / res_path[len("res://"):]
    stem = path.with_suffix("")
    return any(stem.with_suffix(ext).exists() for ext in [path.suffix] + extensions)


# The partners' animations (src/core/Itaios.gd and Melo.gd).
# Stage 12: the walk and fly strips are optional; without them the partners move with their
# idle pose and a procedural bob (CharacterSprite).
PARTNER_ART = ["itaios/itaios_idle", "melo/melo_idle"]


def check_assets(as_errors: bool) -> None:
    for art in PARTNER_ART:
        I.textures.append(("res://art/characters/%s.png" % art, "src/core (Itaios and Melo)"))
    for kind, entries, extensions in (("texture", I.textures, TEXTURE_EXTENSIONS), ("audio", I.audio, AUDIO_EXTENSIONS)):
        missing: dict[str, str] = {}
        for res_path, where in entries:
            if not asset_exists(res_path, extensions):
                missing.setdefault(res_path, where)
        for res_path, where in sorted(missing.items()):
            (R.error if as_errors else R.warn)(where, "missing %s %s" % (kind, res_path))


# --- Main --------------------------------------------------------------------------

CHAPTER_FILES = {
    "items.json": load_items,
    "clues.json": load_clues,
    "myths.json": load_myths,
    "suspects.json": load_suspects,
    "inspections.json": load_inspections,
    "hints.json": load_hints,
    "combinations.json": load_combinations,
    "rooms.json": load_rooms,
    "flashbacks.json": load_flashbacks,
    "minigames.json": load_minigames,
    "chapter.json": load_chapter,
}
# The kind of ID each file defines.
FILE_KINDS = {
    "items.json": "item", "clues.json": "clue", "myths.json": "myth", "suspects.json": "suspect",
    "inspections.json": "inspection", "flashbacks.json": "flashback", "minigames.json": "minigame",
    "rooms.json": "room", "speakers.json": "speaker",
}
# Definitions first, so references can be checked in any order.
LOAD_ORDER = ["items.json", "clues.json", "myths.json", "suspects.json", "inspections.json", "flashbacks.json",
              "minigames.json", "rooms.json", "combinations.json", "hints.json", "chapter.json"]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--assets", action="store_true", help="also list missing art and audio files (warnings)")
    parser.add_argument("--release", action="store_true", help="like --assets, but missing files are errors")
    parser.add_argument("--quiet", action="store_true", help="print errors only, not warnings")
    args = parser.parse_args()

    files = sorted(DATA.rglob("*.json"))
    parsed: dict[Path, object] = {}
    unchecked: set[str] = set()  # kinds whose file did not load: their references are not checked
    for path in files:
        data = load_json(path)
        if data is not None:
            parsed[path] = data
        elif path.name in FILE_KINDS:
            unchecked.add(FILE_KINDS[path.name])
            R.warn(rel(path), "did not load, so references to %s IDs are not checked" % FILE_KINDS[path.name])
        elif path.parent.name == "dialogue":
            unchecked.add("conversation")

    ui_folder = DATA / "ui"
    for path in sorted(p for p in parsed if p.parent == ui_folder):
        load_ui(path, parsed[path])
    for chapter in CHAPTERS:
        folder = DATA / chapter
        for name in LOAD_ORDER:
            path = folder / name
            if path in parsed:
                CHAPTER_FILES[name](path, parsed[path], chapter)
        for path in sorted((folder / "dialogue").glob("*.json")):
            if path in parsed:
                load_dialogue(path, parsed[path], chapter)
    known = {DATA / c / n for c in CHAPTERS for n in CHAPTER_FILES} | {p for p in files if p.parent == ui_folder}
    known |= {p for p in files if p.parent.name == "dialogue"}
    known.add(DATA / ACHIEVEMENTS_FILE)
    for path in files:
        if path not in known:
            R.warn(rel(path), "is not a file the game reads (see CLAUDE.md section 10)")

    achievements = DATA / ACHIEVEMENTS_FILE
    if achievements in parsed:
        load_achievements(achievements, parsed[achievements])
    elif not achievements.exists():
        R.warn(rel(achievements), "does not exist, so the game has no achievements")

    check_project_settings()
    check_room_scenes()

    for kind, entry_id, where in I.refs:
        if kind in unchecked:
            continue
        if kind == "speaker":
            if entry_id not in I.speakers:
                R.error(where, "speaker '%s' is not in data/ui/speakers.json" % entry_id)
        elif not I.has(kind, entry_id):
            R.error(where, "unknown %s '%s'" % (kind, entry_id))
    for line, where, _chapter in I.lines:
        speaker = line.get("speaker")
        if isinstance(speaker, str) and speaker != NARRATOR and not re.fullmatch(r"[a-z0-9_]+", speaker):
            R.error(where, "speaker '%s' must be a lowercase snake_case ID" % speaker)

    for flag, where in sorted(I.flags_used.items()):
        if flag not in I.flags_set:
            R.warn(where, "flag '%s' is checked here, but nothing in data/ or the room scenes ever sets it" % flag)
    for flag, where in sorted(I.flags_set.items()):
        if not re.fullmatch(r"ch[1-5]_[a-z0-9_]+", flag):
            R.warn(where, "flag '%s' should be named <chapter>_<what happened>" % flag)

    if args.assets or args.release:
        check_assets(args.release)

    if not args.quiet:
        for warning in R.warnings:
            print("WARNING  " + warning)
    for error in R.errors:
        print("ERROR    " + error)
    counts = ", ".join("%d %s" % (len(v), k) for k, v in sorted(I.ids.items()))
    print("\nChecked %d JSON files (%s; %d lines): %d error(s), %d warning(s)."
          % (len(files), counts, len(I.line_ids), len(R.errors), len(R.warnings)))
    return 1 if R.errors else 0


if __name__ == "__main__":
    sys.exit(main())
