#!/usr/bin/env python3
"""Static verification script for Typecast (Godot 4.8, gl_compatibility).

Uses Python 3 standard library only. Checks:
1. Case-sensitive res:// path existence across .gd, .tscn, .tres, and project.godot.
2. Valid .tscn ([gd_scene ... format=3]) and .tres ([gd_resource ... format=3]) headers,
   plus matching ExtResource("id") / SubResource("id") declarations.
3. @onready $NodePath / get_node("NodePath") references against matching .tscn node trees.
4. Balanced (), [], {} delimiters in .gd files (skipping strings and # comments).
5. Risky patterns: untyped := with .get( or bracket lookup [...], shadowing `ord`,
   `class_name VirtualJoystick`, gl_compatibility-unsafe nodes/features, and uid:// strings.

Exits non-zero if any hard error is found.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path
from typing import Dict, List, Set, Tuple

ROOT: Path = Path(__file__).resolve().parent.parent

IGNORED_DIRS: Set[str] = {".git", ".godot", ".import", "__pycache__"}

RES_PATH_RE: re.Pattern[str] = re.compile(r'res://([A-Za-z0-9_./\-]+)')
EXT_DECL_RE: re.Pattern[str] = re.compile(r'^\[ext_resource\b[^\]]*\bid="([^"]+)"[^\]]*\]')
SUB_DECL_RE: re.Pattern[str] = re.compile(r'^\[sub_resource\b[^\]]*\bid="([^"]+)"[^\]]*\]')
EXT_REF_RE: re.Pattern[str] = re.compile(r'ExtResource\(\s*"([^"]+)"\s*\)')
SUB_REF_RE: re.Pattern[str] = re.compile(r'SubResource\(\s*"([^"]+)"\s*\)')
NODE_HEADER_RE: re.Pattern[str] = re.compile(r'^\[node\b([^\]]*)\]')
NODE_ATTR_RE: re.Pattern[str] = re.compile(r'\b(name|parent|instance)="([^"]*)"')
SCENE_SCRIPT_RE: re.Pattern[str] = re.compile(r'^\[ext_resource\b[^\]]*\btype="Script"[^\]]*\bpath="(res://[^"]+)"[^\]]*\bid="([^"]+)"')
SCENE_SCRIPT_ALT_RE: re.Pattern[str] = re.compile(r'^\[ext_resource\b[^\]]*\bid="([^"]+)"[^\]]*\bpath="(res://[^"]+)"')
SCRIPT_ASSIGN_RE: re.Pattern[str] = re.compile(r'^script\s*=\s*ExtResource\(\s*"([^"]+)"\s*\)')

ONREADY_DOLLAR_RE: re.Pattern[str] = re.compile(r'@onready\b[^#\n]*?\$(?:"([^"]+)"|([A-Za-z_][A-Za-z0-9_/]*))')
ONREADY_GETNODE_RE: re.Pattern[str] = re.compile(r'@onready\b[^#\n]*?\bget_node\(\s*"([^"]+)"\s*\)')

RISKY_WALRUS_GET_RE: re.Pattern[str] = re.compile(r':=\s*[^#\n]*\.get\s*\(')
RISKY_WALRUS_INDEX_RE: re.Pattern[str] = re.compile(r':=\s*[^#\n]*\[[^\]\n]+\]')
RISKY_WALRUS_JSON_RE: re.Pattern[str] = re.compile(r':=\s*[^#\n]*\bJSON\.parse_string\s*\(')
RISKY_WALRUS_LOAD_RE: re.Pattern[str] = re.compile(r':=\s*[^#\n]*(?<![A-Za-z0-9_.])\bload\s*\(')
RISKY_WALRUS_INST_RE: re.Pattern[str] = re.compile(r':=\s*[^#\n]*\.instantiate\s*\(')
SHADOW_ORD_RE: re.Pattern[str] = re.compile(r'\b(?:var|const)\s+ord\b|\bfunc\s+[A-Za-z0-9_]*\([^)]*\bord\b')
VIRTUAL_JOYSTICK_RE: re.Pattern[str] = re.compile(r'\bclass_name\s+VirtualJoystick\b')
UID_RE: re.Pattern[str] = re.compile(r'uid://[A-Za-z0-9_]+')
FUNC_DECL_RE: re.Pattern[str] = re.compile(r'^\s*(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(')
PRIVATE_CALL_RE: re.Pattern[str] = re.compile(r'(?<![A-Za-z0-9_.])(_[A-Za-z][A-Za-z0-9_]*)\s*\(')

GODOT_VIRTUAL_METHODS: Set[str] = {
    "_ready",
    "_process",
    "_physics_process",
    "_draw",
    "_input",
    "_gui_input",
    "_unhandled_input",
    "_unhandled_key_input",
    "_notification",
    "_init",
    "_enter_tree",
    "_exit_tree",
    "_get",
    "_set",
    "_get_property_list",
    "_to_string",
}

REQUIRED_PROJECT_SETTINGS: Tuple[Tuple[str, str], ...] = (
    ("import/use_multiple_threads", "false"),
    ("renderer/rendering_method", '"gl_compatibility"'),
    ("renderer/rendering_method.mobile", '"gl_compatibility"'),
    ("window/size/viewport_width", "360"),
    ("window/size/viewport_height", "640"),
    ("textures/canvas_textures/default_texture_filter", "0"),
    ("window/stretch/mode", '"viewport"'),
    ("window/stretch/aspect", '"expand"'),
    ("run/main_scene", '"res://scenes/main.tscn"'),
)

FORBIDDEN_RENDER_TOKENS: Tuple[str, ...] = (
    "GPUParticles2D",
    "GPUParticles3D",
    "SDFGI",
    "VolumetricFog",
    "SSAO",
    "SSIL",
)


class Report:
    def __init__(self) -> None:
        self.errors: List[str] = []
        self.warnings: List[str] = []

    def error(self, path: Path, line_no: int | None, msg: str) -> None:
        rel = path.relative_to(ROOT).as_posix()
        loc = f"{rel}:{line_no}" if line_no is not None else rel
        self.errors.append(f"ERROR   [{loc}] {msg}")

    def warn(self, path: Path, line_no: int | None, msg: str) -> None:
        rel = path.relative_to(ROOT).as_posix()
        loc = f"{rel}:{line_no}" if line_no is not None else rel
        self.warnings.append(f"WARNING [{loc}] {msg}")


def iter_project_files() -> Tuple[List[Path], List[Path], List[Path], List[Path]]:
    gd_files: List[Path] = []
    tscn_files: List[Path] = []
    tres_files: List[Path] = []
    godot_files: List[Path] = []

    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = sorted(d for d in dirnames if d not in IGNORED_DIRS)
        for name in sorted(filenames):
            full = Path(dirpath) / name
            if name == "project.godot":
                godot_files.append(full)
            elif name.endswith(".gd"):
                gd_files.append(full)
            elif name.endswith(".tscn"):
                tscn_files.append(full)
            elif name.endswith(".tres"):
                tres_files.append(full)

    return gd_files, tscn_files, tres_files, godot_files


def case_sensitive_exists(rel_path: str) -> bool:
    """Verify every path segment exists with exact case matching."""
    parts = [p for p in rel_path.split("/") if p not in ("", ".")]
    current = ROOT
    for part in parts:
        if part == "..":
            current = current.parent
            continue
        if not current.is_dir():
            return False
        try:
            entries = set(os.listdir(current))
        except OSError:
            return False
        if part not in entries:
            return False
        current = current / part
    return current.exists()


def is_comment_line(path: Path, line: str) -> bool:
    stripped = line.lstrip()
    if path.suffix in (".gd",):
        return stripped.startswith("#")
    # .tscn, .tres, project.godot use ';' for comments
    return stripped.startswith(";")


def strip_gd_comments_and_strings(text: str) -> str:
    """Replace GDScript comments and string literals with spaces, preserving newlines."""
    out: List[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        # Line comment
        if ch == "#":
            while i < n and text[i] != "\n":
                out.append(" ")
                i += 1
            continue
        # Triple-quoted string
        if text[i : i + 3] in ('"""', "'''"):
            quote = text[i : i + 3]
            out.extend([" ", " ", " "])
            i += 3
            while i < n:
                if text[i : i + 3] == quote:
                    out.extend([" ", " ", " "])
                    i += 3
                    break
                if text[i] == "\\" and i + 1 < n:
                    out.append("\n" if text[i + 1] == "\n" else " ")
                    out.append(" ")
                    i += 2
                    continue
                out.append("\n" if text[i] == "\n" else " ")
                i += 1
            continue
        # Single/double-quoted string
        if ch in ('"', "'"):
            quote = ch
            out.append(" ")
            i += 1
            while i < n:
                if text[i] == "\\" and i + 1 < n:
                    out.append("\n" if text[i + 1] == "\n" else " ")
                    out.append(" ")
                    i += 2
                    continue
                if text[i] == quote:
                    out.append(" ")
                    i += 1
                    break
                out.append("\n" if text[i] == "\n" else " ")
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def check_res_paths(path: Path, lines: List[str], report: Report) -> None:
    for idx, line in enumerate(lines, start=1):
        if is_comment_line(path, line):
            continue
        for match in RES_PATH_RE.finditer(line):
            rel = match.group(1)
            if rel.startswith(".godot/") or rel == ".godot":
                continue
            if not case_sensitive_exists(rel):
                report.error(path, idx, f"Missing or case-mismatched resource path: res://{rel}")


def check_uid_strings(path: Path, lines: List[str], report: Report) -> None:
    for idx, line in enumerate(lines, start=1):
        if is_comment_line(path, line):
            continue
        for match in UID_RE.finditer(line):
            report.error(path, idx, f"Unexpected uid:// string found: {match.group(0)}")


def check_forbidden_tokens(path: Path, lines: List[str], report: Report) -> None:
    for idx, line in enumerate(lines, start=1):
        if is_comment_line(path, line):
            continue
        code_part = line
        if path.suffix == ".gd":
            code_part = line.split("#", 1)[0]
        elif path.suffix in (".tscn", ".tres") or path.name == "project.godot":
            code_part = line.split(";", 1)[0]
        for token in FORBIDDEN_RENDER_TOKENS:
            if re.search(rf"\b{re.escape(token)}\b", code_part):
                report.error(path, idx, f"Forbidden gl_compatibility-unsafe token: {token}")


def parse_resource_file(path: Path, lines: List[str], is_scene: bool, report: Report) -> Tuple[Set[str], Set[str]]:
    first_nonempty: Tuple[int, str] | None = None
    for idx, line in enumerate(lines, start=1):
        s = line.strip()
        if not s or s.startswith(";"):
            continue
        first_nonempty = (idx, s)
        break

    expected_tag = "gd_scene" if is_scene else "gd_resource"
    if first_nonempty is None:
        report.error(path, 1, f"Empty file; expected [{expected_tag} ... format=3]")
    else:
        hdr_line_no, hdr = first_nonempty
        if not (hdr.startswith(f"[{expected_tag}") and hdr.endswith("]") and "format=3" in hdr):
            report.error(path, hdr_line_no, f"Invalid header '{hdr}'; expected [{expected_tag} ... format=3]")

    declared_ext: Set[str] = set()
    declared_sub: Set[str] = set()

    for line in lines:
        s = line.strip()
        if s.startswith(";"):
            continue
        m_ext = EXT_DECL_RE.match(s)
        if m_ext:
            declared_ext.add(m_ext.group(1))
        m_sub = SUB_DECL_RE.match(s)
        if m_sub:
            declared_sub.add(m_sub.group(1))

    for idx, line in enumerate(lines, start=1):
        s = line.strip()
        if s.startswith(";"):
            continue
        for m in EXT_REF_RE.finditer(line):
            ref_id = m.group(1)
            if ref_id not in declared_ext:
                report.error(path, idx, f'Undeclared ExtResource("{ref_id}")')
        for m in SUB_REF_RE.finditer(line):
            ref_id = m.group(1)
            if ref_id not in declared_sub:
                report.error(path, idx, f'Undeclared SubResource("{ref_id}")')

    return declared_ext, declared_sub


def parse_scene_nodes(path: Path, lines: List[str]) -> Tuple[Set[str], Dict[str, Set[str]]]:
    """Return (all_node_paths_from_root, script_res_path -> set of node_paths that attach it)."""
    ext_scripts: Dict[str, str] = {}
    all_nodes: Set[str] = set()
    script_to_nodes: Dict[str, Set[str]] = {}
    root_name: str | None = None
    current_node_path: str | None = None

    for line in lines:
        s = line.strip()
        if s.startswith("[ext_resource") and 'type="Script"' in s:
            m_id = re.search(r'\bid="([^"]+)"', s)
            m_path = re.search(r'\bpath="(res://[^"]+)"', s)
            if m_id and m_path:
                ext_scripts[m_id.group(1)] = m_path.group(1)
            continue

        m_node = NODE_HEADER_RE.match(s)
        if m_node:
            attrs = dict(NODE_ATTR_RE.findall(m_node.group(1)))
            node_name = attrs.get("name", "")
            parent = attrs.get("parent")
            if parent is None:
                root_name = node_name
                current_node_path = "."
            elif parent == ".":
                current_node_path = node_name
            else:
                current_node_path = f"{parent}/{node_name}"
            if current_node_path:
                all_nodes.add(current_node_path)
            continue

        if s.startswith("["):
            current_node_path = None
            continue

        if current_node_path is not None:
            m_script = SCRIPT_ASSIGN_RE.match(s)
            if m_script:
                ext_id = m_script.group(1)
                if ext_id in ext_scripts:
                    script_path = ext_scripts[ext_id]
                    script_to_nodes.setdefault(script_path, set()).add(current_node_path)

    return all_nodes, script_to_nodes


def check_balanced_delimiters(path: Path, text: str, report: Report) -> None:
    cleaned = strip_gd_comments_and_strings(text)
    pairs: Dict[str, str] = {")": "(", "]": "[", "}": "{"}
    stack: List[Tuple[str, int]] = []
    line_no = 1
    for ch in cleaned:
        if ch == "\n":
            line_no += 1
            continue
        if ch in "([{":
            stack.append((ch, line_no))
        elif ch in ")]}":
            expected = pairs[ch]
            if not stack:
                report.error(path, line_no, f"Unmatched closing delimiter '{ch}'")
                return
            top_ch, top_line = stack.pop()
            if top_ch != expected:
                report.error(
                    path,
                    line_no,
                    f"Mismatched delimiter '{ch}' (expected closing for '{top_ch}' opened on line {top_line})",
                )
                return
    if stack:
        top_ch, top_line = stack[-1]
        report.error(path, top_line, f"Unclosed delimiter '{top_ch}'")


def check_gd_risky_patterns(path: Path, lines: List[str], report: Report) -> None:
    cleaned_lines = strip_gd_comments_and_strings("\n".join(lines)).splitlines()
    current_func_start = 0
    for idx, (orig, clean) in enumerate(zip(lines, cleaned_lines), start=1):
        stripped_orig = orig.lstrip()
        if stripped_orig.startswith("func ") or stripped_orig.startswith("static func "):
            current_func_start = idx - 1
        if stripped_orig.startswith("#"):
            continue
        if VIRTUAL_JOYSTICK_RE.search(clean):
            report.error(path, idx, "Custom class_name 'VirtualJoystick' collides with Godot 4.8 built-in")
        if SHADOW_ORD_RE.search(clean):
            report.warn(path, idx, "Identifier 'ord' shadows built-in function ord()")
        if RISKY_WALRUS_GET_RE.search(clean):
            report.warn(path, idx, "Risky ':=' with .get() — use explicit static type instead")
        elif RISKY_WALRUS_INDEX_RE.search(clean):
            report.warn(path, idx, "Risky ':=' with bracket lookup [...] — use explicit static type instead")
        elif RISKY_WALRUS_JSON_RE.search(clean):
            report.warn(path, idx, "Risky ':=' with JSON.parse_string() — use explicit static type instead")
        elif RISKY_WALRUS_LOAD_RE.search(clean):
            report.warn(path, idx, "Risky ':=' with load() — use explicit static type instead")
        elif RISKY_WALRUS_INST_RE.search(clean):
            report.warn(path, idx, "Risky ':=' with .instantiate() — use explicit static type instead")
        if "Input.vibrate_handheld" in clean or "DisplayServer.get_display_safe_area" in clean:
            enclosing = "\n".join(lines[current_func_start:idx - 1])
            if 'OS.has_feature("mobile")' not in enclosing and "OS.has_feature('mobile')" not in enclosing:
                api_name = (
                    "Input.vibrate_handheld"
                    if "Input.vibrate_handheld" in clean
                    else "DisplayServer.get_display_safe_area"
                )
                report.warn(
                    path,
                    idx,
                    f"{api_name}() should be guarded by OS.has_feature(\"mobile\") in the enclosing function",
                )


def check_private_calls(path: Path, text: str, report: Report) -> None:
    cleaned_lines = strip_gd_comments_and_strings(text).splitlines()
    declared_funcs: Set[str] = set()
    for clean in cleaned_lines:
        m_decl = FUNC_DECL_RE.match(clean)
        if m_decl:
            declared_funcs.add(m_decl.group(1))

    for idx, clean in enumerate(cleaned_lines, start=1):
        if FUNC_DECL_RE.match(clean):
            continue
        for m_call in PRIVATE_CALL_RE.finditer(clean):
            fn_name = m_call.group(1)
            if fn_name in GODOT_VIRTUAL_METHODS:
                continue
            if fn_name not in declared_funcs:
                report.error(path, idx, f"Bare call to undeclared private method '{fn_name}()'")


def check_project_godot(path: Path, lines: List[str], report: Report) -> None:
    entries: Dict[str, str] = {}
    for line in lines:
        s = line.strip()
        if not s or s.startswith(";") or s.startswith("["):
            continue
        if "=" in s:
            k, v = s.split("=", 1)
            entries[k.strip()] = v.strip()
    for req_key, req_val in REQUIRED_PROJECT_SETTINGS:
        actual = entries.get(req_key)
        if actual != req_val:
            report.error(
                path,
                None,
                f"project.godot invariant violated: expected {req_key}={req_val}, found {actual!r}",
            )


def check_onready_paths(
    gd_files: List[Path],
    scene_node_map: Dict[Path, Set[str]],
    script_scene_links: Dict[str, List[Tuple[Path, str]]],
    report: Report,
) -> None:
    for gd_path in gd_files:
        rel_res = f"res://{gd_path.relative_to(ROOT).as_posix()}"
        links = script_scene_links.get(rel_res, [])
        lines = gd_path.read_text(encoding="utf-8").splitlines()
        refs: List[Tuple[int, str]] = []
        for idx, line in enumerate(lines, start=1):
            if line.lstrip().startswith("#"):
                continue
            code_part = line.split("#", 1)[0]
            for m in ONREADY_DOLLAR_RE.finditer(code_part):
                refs.append((idx, m.group(1) or m.group(2)))
            for m in ONREADY_GETNODE_RE.finditer(code_part):
                refs.append((idx, m.group(1)))

        if not refs:
            continue
        if not links:
            for idx, node_ref in refs:
                report.warn(gd_path, idx, f"@onready node '{node_ref}' has no matching .tscn attaching this script")
            continue

        for scene_path, base_node in links:
            all_nodes = scene_node_map[scene_path]
            for idx, node_ref in refs:
                if node_ref.startswith("%"):
                    # Scene-unique node heuristic
                    report.warn(gd_path, idx, f"Scene-unique node reference '{node_ref}' skipped by heuristic check")
                    continue
                target = node_ref if base_node == "." else f"{base_node}/{node_ref}"
                if target not in all_nodes:
                    scene_rel = scene_path.relative_to(ROOT).as_posix()
                    report.error(
                        gd_path,
                        idx,
                        f"@onready node '{node_ref}' (resolved '{target}') not found in {scene_rel}",
                    )


WORDS_JSON_PATH: Path = ROOT / "data" / "words.json"
WORD_BUCKET_RULES: Dict[str, Tuple[int, int]] = {
    "short_3_4": (3, 4),
    "mid_5": (5, 5),
    "long_6_7": (6, 7),
    "rare_rune": (3, 7),
    "boss_8_9": (8, 9),
}
RARE_RUNE_CHARS: Set[str] = {"Q", "X", "Z", "J", "K"}
UPPER_ASCII_RE: re.Pattern[str] = re.compile(r"^[A-Z]+$")


def check_words_json(report: Report) -> int:
    if not WORDS_JSON_PATH.exists():
        report.error(WORDS_JSON_PATH, None, "Missing data/words.json")
        return 0
    try:
        data = json.loads(WORDS_JSON_PATH.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        report.error(WORDS_JSON_PATH, exc.lineno, f"Invalid JSON: {exc.msg}")
        return 0

    if not isinstance(data, dict):
        report.error(WORDS_JSON_PATH, None, "Root JSON value must be an object mapping bucket keys to word arrays")
        return 0

    expected_keys = set(WORD_BUCKET_RULES.keys())
    actual_keys = set(data.keys())
    if actual_keys != expected_keys:
        missing = sorted(expected_keys - actual_keys)
        extra = sorted(actual_keys - expected_keys)
        if missing:
            report.error(WORDS_JSON_PATH, None, f"Missing word bucket(s): {', '.join(missing)}")
        if extra:
            report.error(WORDS_JSON_PATH, None, f"Unexpected word bucket(s): {', '.join(extra)}")

    seen_words: Dict[str, str] = {}
    total_words = 0
    for bucket, (min_len, max_len) in WORD_BUCKET_RULES.items():
        raw_list = data.get(bucket)
        if not isinstance(raw_list, list) or not raw_list:
            report.error(WORDS_JSON_PATH, None, f"Bucket '{bucket}' must be a non-empty list of strings")
            continue
        for idx, item in enumerate(raw_list):
            if not isinstance(item, str):
                report.error(WORDS_JSON_PATH, None, f"Bucket '{bucket}'[{idx}] is not a string")
                continue
            if not UPPER_ASCII_RE.match(item):
                report.error(WORDS_JSON_PATH, None, f"Word '{item}' in '{bucket}' must be strictly uppercase ASCII A-Z")
            if not (min_len <= len(item) <= max_len):
                report.error(
                    WORDS_JSON_PATH,
                    None,
                    f"Word '{item}' in '{bucket}' has length {len(item)} (expected {min_len}..{max_len})",
                )
            if bucket == "rare_rune" and not any(ch in RARE_RUNE_CHARS for ch in item):
                report.error(
                    WORDS_JSON_PATH,
                    None,
                    f"Word '{item}' in 'rare_rune' must contain at least one of Q, X, Z, J, K",
                )
            if item in seen_words:
                report.error(
                    WORDS_JSON_PATH,
                    None,
                    f"Duplicate word '{item}' in '{bucket}' (already in '{seen_words[item]}')",
                )
            else:
                seen_words[item] = bucket
            total_words += 1

    return total_words


def main() -> int:
    report = Report()
    gd_files, tscn_files, tres_files, godot_files = iter_project_files()

    scene_node_map: Dict[Path, Set[str]] = {}
    script_scene_links: Dict[str, List[Tuple[Path, str]]] = {}

    for p in godot_files:
        lines = p.read_text(encoding="utf-8").splitlines()
        check_res_paths(p, lines, report)
        check_uid_strings(p, lines, report)
        check_forbidden_tokens(p, lines, report)
        check_project_godot(p, lines, report)

    for p in tres_files:
        lines = p.read_text(encoding="utf-8").splitlines()
        parse_resource_file(p, lines, is_scene=False, report=report)
        check_res_paths(p, lines, report)
        check_uid_strings(p, lines, report)
        check_forbidden_tokens(p, lines, report)

    for p in tscn_files:
        lines = p.read_text(encoding="utf-8").splitlines()
        parse_resource_file(p, lines, is_scene=True, report=report)
        check_res_paths(p, lines, report)
        check_uid_strings(p, lines, report)
        check_forbidden_tokens(p, lines, report)
        all_nodes, script_to_nodes = parse_scene_nodes(p, lines)
        scene_node_map[p] = all_nodes
        for script_res, base_nodes in script_to_nodes.items():
            for base_node in base_nodes:
                script_scene_links.setdefault(script_res, []).append((p, base_node))

    for p in gd_files:
        text = p.read_text(encoding="utf-8")
        lines = text.splitlines()
        check_res_paths(p, lines, report)
        check_uid_strings(p, lines, report)
        check_forbidden_tokens(p, lines, report)
        check_balanced_delimiters(p, text, report)
        check_gd_risky_patterns(p, lines, report)
        check_private_calls(p, text, report)

    check_onready_paths(gd_files, scene_node_map, script_scene_links, report)
    word_count = check_words_json(report)

    total_files = len(gd_files) + len(tscn_files) + len(tres_files) + len(godot_files)
    print(f"Typecast static check scanned {total_files} file(s): "
          f"{len(gd_files)} .gd, {len(tscn_files)} .tscn, {len(tres_files)} .tres, {len(godot_files)} project.godot"
          f" (+ data/words.json: {word_count} word(s))")

    if report.warnings:
        print("\nWarnings:")
        for w in report.warnings:
            print(f"  {w}")

    if report.errors:
        print("\nErrors:")
        for e in report.errors:
            print(f"  {e}")

    print(f"\nSummary: {len(report.errors)} error(s), {len(report.warnings)} warning(s)")
    if report.errors:
        print("RESULT: FAIL")
        return 1
    print("RESULT: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
