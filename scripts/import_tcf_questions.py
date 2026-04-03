#!/usr/bin/env python3
"""TCF importer template.

Reads local text files and/or image folders, extracts OCR text (EasyOCR or Gemini),
then calls an LLM API to structure questions and generate grammar/vocabulary
analysis JSON aligned with schema.sql.

Expected input format per block (example):
---
Niveau: A1
Skill: READING
Type: MCQ
Question: Choisissez la bonne reponse.
A) Je vais au marche.
B) Je vont au marche.
C) Je vas au marche.
D) Je aller au marche.
Answer: A
---
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import mimetypes
import os
import re
import sys
from dataclasses import dataclass, asdict
from pathlib import Path
from typing import Any, Iterable
from urllib import request, error


BLOCK_SPLIT_RE = re.compile(r"\n\s*---\s*\n", re.MULTILINE)
QUESTION_RE = re.compile(r"Question\s*:\s*(.+)", re.IGNORECASE)
LEVEL_RE = re.compile(r"Niveau\s*:\s*(A1|A2|B1|B2|C1|C2)", re.IGNORECASE)
SKILL_RE = re.compile(r"Skill\s*:\s*([A-Z_]+)", re.IGNORECASE)
TYPE_RE = re.compile(r"Type\s*:\s*([A-Za-z0-9_\-]+)", re.IGNORECASE)
ANSWER_RE = re.compile(r"Answer\s*:\s*([A-Z])", re.IGNORECASE)
CHOICE_RE = re.compile(r"^([A-H])\)\s+(.+)$", re.MULTILINE)
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tiff"}
ENV_FILE_NAME = ".env"


@dataclass
class ParsedQuestion:
    source_file: str
    proficiency_level: str
    skill_category: str
    question_type: str
    prompt: str
    choices: list[dict[str, Any]]
    correct_answer_key: str


@dataclass
class EnrichedQuestion:
    parsed: ParsedQuestion
    grammar_notes: list[dict[str, Any]]
    vocabulary_notes: list[dict[str, Any]]
    general_explanation: str
    test_taking_tip: str


def load_local_env_or_raise() -> Path:
    script_dir = Path(__file__).resolve().parent
    env_path = script_dir / ENV_FILE_NAME

    if not env_path.exists():
        raise RuntimeError(
            f"Missing {ENV_FILE_NAME} in {script_dir}. "
            "Copy .env.example to .env and fill required keys first."
        )

    try:
        from dotenv import load_dotenv
    except ImportError as exc:
        raise RuntimeError(
            "python-dotenv is required. Install with: pip install python-dotenv"
        ) from exc

    load_dotenv(dotenv_path=env_path, override=False)
    return env_path


def validate_startup_env(args: argparse.Namespace) -> None:
    missing_vars: list[str] = []

    # LLM keys are required whenever OCR mode is used or LLM enrichment is enabled.
    if args.enable_llm or args.image_dir:
        if not os.getenv("LLM_API_KEY", "").strip():
            missing_vars.append("LLM_API_KEY")

    # Gemini OCR requires Gemini key.
    if args.image_dir and args.ocr_provider == "gemini":
        if not os.getenv("GEMINI_API_KEY", "").strip():
            missing_vars.append("GEMINI_API_KEY")

    # DB writes require connection URL.
    if args.write_db:
        db_url = (args.database_url or "").strip() or os.getenv("DATABASE_URL", "").strip()
        if not db_url:
            missing_vars.append("DATABASE_URL")

    if missing_vars:
        missing_text = ", ".join(sorted(set(missing_vars)))
        raise RuntimeError(
            "Missing required environment variables: "
            f"{missing_text}. Please update your .env file."
        )


def _prompt_hash(prompt: str) -> str:
    return hashlib.sha256(prompt.strip().encode("utf-8")).hexdigest()


def _connect_db(database_url: str):
    try:
        import psycopg2
    except ImportError as exc:
        raise RuntimeError("psycopg2 is required for --write-db. Install with: pip install psycopg2-binary") from exc

    return psycopg2.connect(database_url)


def _resolve_level_id(cur, proficiency_level: str) -> int:
    cur.execute("SELECT id FROM proficiency_levels WHERE code = %s", (proficiency_level,))
    row = cur.fetchone()
    if not row:
        raise RuntimeError(f"proficiency_levels has no row for code={proficiency_level}")
    return int(row[0])


def _resolve_skill_category_id(cur, skill_category: str) -> int:
    cur.execute("SELECT id FROM skill_categories WHERE code = %s", (skill_category,))
    row = cur.fetchone()
    if not row:
        raise RuntimeError(f"skill_categories has no row for code={skill_category}")
    return int(row[0])


def _resolve_grammar_library_id(cur, grammar_note: dict[str, Any]) -> int | None:
    slug = str(grammar_note.get("library_slug", "")).strip()
    if not slug:
        return None
    cur.execute("SELECT id FROM grammar_library WHERE slug = %s", (slug,))
    row = cur.fetchone()
    return int(row[0]) if row else None


def _question_exists_by_hash(cur, prompt_hash: str, prompt: str) -> bool:
    cur.execute("SELECT id FROM questions WHERE prompt_hash = %s LIMIT 1", (prompt_hash,))
    if cur.fetchone():
        return True

    # Backward compatibility for old rows created before prompt_hash existed.
    cur.execute("SELECT id FROM questions WHERE prompt = %s LIMIT 1", (prompt,))
    return cur.fetchone() is not None


def _insert_one_question_transaction(cur, item: EnrichedQuestion) -> bool:
    parsed = item.parsed
    prompt_hash = _prompt_hash(parsed.prompt)

    if _question_exists_by_hash(cur, prompt_hash=prompt_hash, prompt=parsed.prompt):
        return False

    level_id = _resolve_level_id(cur, parsed.proficiency_level)
    skill_category_id = _resolve_skill_category_id(cur, parsed.skill_category)

    cur.execute(
        """
        INSERT INTO questions (level_id, skill_category_id, question_type, prompt, context_text, prompt_hash)
        VALUES (%s, %s, %s, %s, %s, %s)
        RETURNING id
        """,
        (level_id, skill_category_id, parsed.question_type, parsed.prompt, None, prompt_hash),
    )
    question_id = int(cur.fetchone()[0])

    for idx, choice in enumerate(parsed.choices, start=1):
        cur.execute(
            """
            INSERT INTO question_choices (question_id, choice_key, choice_text, is_correct, position)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (
                question_id,
                choice["choice_key"],
                choice["choice_text"],
                bool(choice.get("is_correct", False)),
                int(choice.get("position", idx)),
            ),
        )

    cur.execute(
        """
        INSERT INTO question_explanations (question_id, general_explanation, test_taking_tip)
        VALUES (%s, %s, %s)
        """,
        (question_id, item.general_explanation or None, item.test_taking_tip or None),
    )

    for idx, grammar_note in enumerate(item.grammar_notes, start=1):
        cur.execute(
            """
            INSERT INTO question_grammar_explanations (
                question_id,
                grammar_library_id,
                title,
                explanation,
                example_sentence,
                position
            )
            VALUES (%s, %s, %s, %s, %s, %s)
            """,
            (
                question_id,
                _resolve_grammar_library_id(cur, grammar_note),
                str(grammar_note.get("title", "")).strip() or "Grammar note",
                str(grammar_note.get("explanation", "")).strip() or "",
                (str(grammar_note.get("example_sentence", "")).strip() or None),
                int(grammar_note.get("position", idx)),
            ),
        )

    for idx, vocab_note in enumerate(item.vocabulary_notes, start=1):
        cur.execute(
            """
            INSERT INTO question_vocabulary_explanations (
                question_id,
                term,
                part_of_speech,
                cefr_code,
                meaning_en,
                meaning_fr,
                usage_note,
                example_sentence,
                position
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
            """,
            (
                question_id,
                str(vocab_note.get("term", "")).strip() or "N/A",
                (str(vocab_note.get("part_of_speech", "")).strip() or None),
                (str(vocab_note.get("cefr_code", "")).strip().upper() or None),
                (str(vocab_note.get("meaning_en", "")).strip() or None),
                (str(vocab_note.get("meaning_fr", "")).strip() or None),
                (str(vocab_note.get("usage_note", "")).strip() or None),
                (str(vocab_note.get("example_sentence", "")).strip() or None),
                int(vocab_note.get("position", idx)),
            ),
        )

    return True


def write_to_database(enriched: list[EnrichedQuestion], database_url: str) -> tuple[int, int]:
    inserted = 0
    skipped_duplicates = 0

    with _connect_db(database_url) as conn:
        conn.autocommit = False

        for item in enriched:
            try:
                with conn.cursor() as cur:
                    created = _insert_one_question_transaction(cur, item)
                    if created:
                        conn.commit()
                        inserted += 1
                    else:
                        conn.rollback()
                        skipped_duplicates += 1
            except Exception:
                conn.rollback()
                raise

    return inserted, skipped_duplicates


def _call_openai_compatible_json(messages: list[dict[str, str]], temperature: float = 0.2) -> dict[str, Any]:
    api_key = os.getenv("LLM_API_KEY", "")
    model = os.getenv("LLM_MODEL", "gpt-4.1-mini")
    base_url = os.getenv("LLM_BASE_URL", "https://api.openai.com/v1/chat/completions")

    if not api_key:
        raise RuntimeError("Missing LLM_API_KEY environment variable.")

    payload = {
        "model": model,
        "temperature": temperature,
        "response_format": {"type": "json_object"},
        "messages": messages,
    }

    req = request.Request(
        base_url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {api_key}",
        },
        method="POST",
    )

    try:
        with request.urlopen(req, timeout=60) as resp:
            body = json.loads(resp.read().decode("utf-8"))
    except error.HTTPError as exc:
        raise RuntimeError(f"LLM API HTTP error: {exc.code} {exc.reason}") from exc
    except error.URLError as exc:
        raise RuntimeError(f"LLM API connection error: {exc}") from exc

    content = body["choices"][0]["message"]["content"]
    return json.loads(content)


def parse_block(block: str, source_file: str) -> ParsedQuestion | None:
    level_match = LEVEL_RE.search(block)
    skill_match = SKILL_RE.search(block)
    type_match = TYPE_RE.search(block)
    question_match = QUESTION_RE.search(block)
    answer_match = ANSWER_RE.search(block)
    choices = [
        {"choice_key": key.upper(), "choice_text": text.strip()}
        for key, text in CHOICE_RE.findall(block)
    ]

    required = [level_match, skill_match, type_match, question_match, answer_match]
    if not all(required) or len(choices) < 2:
        return None

    correct_key = answer_match.group(1).upper()
    for c in choices:
        c["is_correct"] = c["choice_key"] == correct_key

    return ParsedQuestion(
        source_file=source_file,
        proficiency_level=level_match.group(1).upper(),
        skill_category=skill_match.group(1).upper(),
        question_type=type_match.group(1).upper(),
        prompt=question_match.group(1).strip(),
        choices=choices,
        correct_answer_key=correct_key,
    )


def parse_text_file(path: Path) -> list[ParsedQuestion]:
    content = path.read_text(encoding="utf-8")
    blocks = [b.strip() for b in BLOCK_SPLIT_RE.split(content) if b.strip()]
    parsed: list[ParsedQuestion] = []
    for block in blocks:
        q = parse_block(block, str(path))
        if q:
            parsed.append(q)
    return parsed


def collect_image_files(image_dir: Path, recursive: bool = True) -> list[Path]:
    if not image_dir.exists() or not image_dir.is_dir():
        raise FileNotFoundError(f"Image directory does not exist: {image_dir}")

    pattern = "**/*" if recursive else "*"
    files = [p for p in image_dir.glob(pattern) if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS]
    return sorted(files)


def ocr_with_easyocr(image_path: Path, ocr_langs: list[str]) -> str:
    try:
        import easyocr
    except ImportError as exc:
        raise RuntimeError(
            "EasyOCR is not installed. Install it with: pip install easyocr"
        ) from exc

    reader = easyocr.Reader(ocr_langs, gpu=False)
    parts = reader.readtext(str(image_path), detail=0, paragraph=True)
    return "\n".join([p.strip() for p in parts if p.strip()])


def ocr_with_gemini(image_path: Path) -> str:
    gemini_key = os.getenv("GEMINI_API_KEY", "")
    gemini_model = os.getenv("GEMINI_MODEL", "gemini-1.5-flash")

    if not gemini_key:
        raise RuntimeError("Missing GEMINI_API_KEY environment variable for Gemini OCR.")

    mime_type = mimetypes.guess_type(str(image_path))[0] or "image/png"
    image_b64 = base64.b64encode(image_path.read_bytes()).decode("utf-8")
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/{gemini_model}:generateContent"
        f"?key={gemini_key}"
    )

    payload = {
        "contents": [
            {
                "parts": [
                    {
                        "text": (
                            "Extract all visible French text from this TCF exam screenshot. "
                            "Return plain text only, preserving line breaks and option letters if present."
                        )
                    },
                    {
                        "inline_data": {
                            "mime_type": mime_type,
                            "data": image_b64,
                        }
                    },
                ]
            }
        ]
    }

    req = request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )

    try:
        with request.urlopen(req, timeout=90) as resp:
            body = json.loads(resp.read().decode("utf-8"))
    except error.HTTPError as exc:
        raise RuntimeError(f"Gemini OCR HTTP error: {exc.code} {exc.reason}") from exc
    except error.URLError as exc:
        raise RuntimeError(f"Gemini OCR connection error: {exc}") from exc

    parts: list[str] = []
    for candidate in body.get("candidates", []):
        content = candidate.get("content", {})
        for part in content.get("parts", []):
            text = part.get("text")
            if text:
                parts.append(text)

    text_out = "\n".join(parts).strip()
    if not text_out:
        raise RuntimeError(f"Gemini OCR returned empty text for {image_path}")
    return text_out


def extract_text_from_image(image_path: Path, provider: str, ocr_langs: list[str]) -> str:
    if provider == "easyocr":
        return ocr_with_easyocr(image_path, ocr_langs)
    if provider == "gemini":
        return ocr_with_gemini(image_path)
    raise ValueError(f"Unsupported OCR provider: {provider}")


def _normalize_parsed_question(data: dict[str, Any], source_file: str) -> ParsedQuestion:
    choices_in = data.get("choices", [])
    if not isinstance(choices_in, list) or len(choices_in) < 2:
        raise RuntimeError(f"LLM structured parse returned invalid choices for {source_file}")

    choices: list[dict[str, Any]] = []
    for idx, raw_choice in enumerate(choices_in, start=1):
        key = str(raw_choice.get("choice_key", "")).strip().upper()
        text = str(raw_choice.get("choice_text", "")).strip()
        is_correct = bool(raw_choice.get("is_correct", False))
        if not key or not text:
            continue
        choices.append(
            {
                "choice_key": key,
                "choice_text": text,
                "is_correct": is_correct,
                "position": raw_choice.get("position", idx),
            }
        )

    if len(choices) < 2:
        raise RuntimeError(f"LLM structured parse did not return enough valid choices for {source_file}")

    correct_key = str(data.get("correct_answer_key", "")).strip().upper()
    if not correct_key:
        for c in choices:
            if c.get("is_correct"):
                correct_key = c["choice_key"]
                break

    if not correct_key:
        raise RuntimeError(f"LLM structured parse did not return a correct answer key for {source_file}")

    for c in choices:
        c["is_correct"] = c["choice_key"] == correct_key

    return ParsedQuestion(
        source_file=source_file,
        proficiency_level=str(data.get("proficiency_level", "")).upper().strip(),
        skill_category=str(data.get("skill_category", "")).upper().strip(),
        question_type=str(data.get("question_type", "MCQ")).upper().strip() or "MCQ",
        prompt=str(data.get("prompt", "")).strip(),
        choices=choices,
        correct_answer_key=correct_key,
    )


def call_llm_structured_parse_api(raw_text: str, source_file: str) -> ParsedQuestion:
    system_prompt = (
        "You are a TCF Canada exam data structuring assistant. "
        "Return strict JSON only."
    )
    user_prompt = {
        "task": "extract_structured_question_from_ocr_text",
        "source_file": source_file,
        "output_schema": {
            "proficiency_level": "A1|A2|B1|B2|C1|C2",
            "skill_category": "LISTENING|READING|SPEAKING|WRITING|GRAMMAR|VOCABULARY",
            "question_type": "MCQ|SHORT_ANSWER|OTHER",
            "prompt": "string",
            "choices": [
                {
                    "choice_key": "A|B|C|D|...",
                    "choice_text": "string",
                    "is_correct": "boolean"
                }
            ],
            "correct_answer_key": "A|B|C|D|..."
        },
        "constraints": [
            "If level is not explicit, infer best CEFR estimate.",
            "If skill category is not explicit, infer from content (listening/reading/etc).",
            "Choices must preserve original wording as much as possible.",
            "Do not include markdown fences."
        ],
        "ocr_text": raw_text,
    }

    parsed_data = _call_openai_compatible_json(
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": json.dumps(user_prompt, ensure_ascii=False)},
        ],
        temperature=0.0,
    )
    parsed_question = _normalize_parsed_question(parsed_data, source_file=source_file)

    if not parsed_question.prompt:
        raise RuntimeError(f"LLM structured parse did not return a prompt for {source_file}")
    if parsed_question.proficiency_level not in {"A1", "A2", "B1", "B2", "C1", "C2"}:
        raise RuntimeError(f"Invalid proficiency level from LLM for {source_file}: {parsed_question.proficiency_level}")
    if parsed_question.skill_category not in {"LISTENING", "READING", "SPEAKING", "WRITING", "GRAMMAR", "VOCABULARY"}:
        raise RuntimeError(f"Invalid skill category from LLM for {source_file}: {parsed_question.skill_category}")

    return parsed_question


def parse_images_with_ocr_and_llm(image_dir: Path, provider: str, ocr_langs: list[str], recursive: bool) -> list[ParsedQuestion]:
    image_files = collect_image_files(image_dir, recursive=recursive)
    parsed: list[ParsedQuestion] = []

    for image_path in image_files:
        raw_text = extract_text_from_image(image_path, provider=provider, ocr_langs=ocr_langs)
        if not raw_text.strip():
            continue

        parsed_question = call_llm_structured_parse_api(raw_text=raw_text, source_file=str(image_path))
        parsed.append(parsed_question)

    return parsed


def call_llm_analysis_api(parsed: ParsedQuestion) -> dict[str, Any]:
    system_prompt = (
        "You are a French language assessment expert for TCF Canada. "
        "Return strict JSON only."
    )

    user_prompt = {
        "task": "analyze_question",
        "schema_requirements": {
            "grammar_notes": [
                {
                    "title": "string",
                    "explanation": "string",
                    "example_sentence": "string",
                    "position": "integer starting at 1",
                    "library_slug": "short-slug-for-grammar-library"
                }
            ],
            "vocabulary_notes": [
                {
                    "term": "string",
                    "part_of_speech": "string",
                    "cefr_code": "A1|A2|B1|B2|C1|C2",
                    "meaning_en": "string",
                    "meaning_fr": "string",
                    "usage_note": "string",
                    "example_sentence": "string",
                    "position": "integer starting at 1"
                }
            ],
            "general_explanation": "string",
            "test_taking_tip": "string"
        },
        "question_payload": asdict(parsed),
        "constraints": [
            "Use French examples where useful.",
            "Prefer concise and pedagogical notes.",
            "Grammar notes should map to reusable concepts."
        ]
    }

    return _call_openai_compatible_json(
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": json.dumps(user_prompt, ensure_ascii=False)},
        ],
        temperature=0.2,
    )


def enrich_questions(parsed_questions: Iterable[ParsedQuestion], enable_llm: bool) -> list[EnrichedQuestion]:
    enriched: list[EnrichedQuestion] = []

    for parsed in parsed_questions:
        if enable_llm:
            analysis = call_llm_analysis_api(parsed)
        else:
            analysis = {
                "grammar_notes": [],
                "vocabulary_notes": [],
                "general_explanation": "",
                "test_taking_tip": "",
            }

        enriched.append(
            EnrichedQuestion(
                parsed=parsed,
                grammar_notes=analysis.get("grammar_notes", []),
                vocabulary_notes=analysis.get("vocabulary_notes", []),
                general_explanation=analysis.get("general_explanation", ""),
                test_taking_tip=analysis.get("test_taking_tip", ""),
            )
        )

    return enriched


def write_output_json(path: Path, enriched: list[EnrichedQuestion]) -> None:
    output = []
    for item in enriched:
        output.append(
            {
                "question": {
                    "proficiency_level": item.parsed.proficiency_level,
                    "skill_category": item.parsed.skill_category,
                    "question_type": item.parsed.question_type,
                    "prompt": item.parsed.prompt,
                    "choices": item.parsed.choices,
                    "correct_answer_key": item.parsed.correct_answer_key,
                },
                "question_explanations": {
                    "general_explanation": item.general_explanation,
                    "test_taking_tip": item.test_taking_tip,
                },
                "question_grammar_explanations": item.grammar_notes,
                "question_vocabulary_explanations": item.vocabulary_notes,
                "source_file": item.parsed.source_file,
            }
        )

    path.write_text(json.dumps(output, ensure_ascii=False, indent=2), encoding="utf-8")


def collect_input_files(input_path: Path) -> list[Path]:
    if input_path.is_file():
        return [input_path]
    if input_path.is_dir():
        return sorted(input_path.glob("*.txt"))
    raise FileNotFoundError(f"Input path does not exist: {input_path}")


def main() -> int:
    try:
        env_path = load_local_env_or_raise()
    except RuntimeError as exc:
        print(f"Startup validation failed: {exc}", file=sys.stderr)
        return 1

    parser = argparse.ArgumentParser(
        description="Import TCF questions from text files and/or image OCR, then enrich with LLM analysis."
    )
    parser.add_argument("--input", help="Path to a .txt file or a folder of .txt files")
    parser.add_argument(
        "--image-dir",
        help="Path to image folder (example: TCF/听力/听力1) to run OCR + LLM structuring",
    )
    parser.add_argument(
        "--ocr-provider",
        choices=["easyocr", "gemini"],
        default="easyocr",
        help="OCR backend for image mode",
    )
    parser.add_argument(
        "--ocr-langs",
        default="fr,en",
        help="Comma-separated OCR languages for EasyOCR, e.g. fr,en",
    )
    parser.add_argument(
        "--ocr-non-recursive",
        action="store_true",
        help="Disable recursive image traversal",
    )
    parser.add_argument("--output", default="parsed_questions.json", help="Output JSON file path")
    parser.add_argument(
        "--enable-llm",
        action="store_true",
        help="Call the LLM API to generate grammar/vocabulary analysis (required for OCR mode)",
    )
    parser.add_argument(
        "--write-db",
        action="store_true",
        help="Write parsed/enriched questions directly into PostgreSQL",
    )
    parser.add_argument(
        "--database-url",
        default=os.getenv("DATABASE_URL", ""),
        help="PostgreSQL connection URL (defaults to DATABASE_URL env var)",
    )
    args = parser.parse_args()

    try:
        validate_startup_env(args)
    except RuntimeError as exc:
        print(f"Startup validation failed: {exc}", file=sys.stderr)
        return 1

    output_path = Path(args.output).expanduser().resolve()
    parsed_questions: list[ParsedQuestion] = []

    if args.input:
        input_path = Path(args.input).expanduser().resolve()
        files = collect_input_files(input_path)
        if not files:
            print("No .txt files found.", file=sys.stderr)
            return 1

        for path in files:
            parsed_questions.extend(parse_text_file(path))

    if args.image_dir:
        if not args.enable_llm:
            print("OCR mode requires --enable-llm because OCR text is structured by LLM.", file=sys.stderr)
            return 1

        image_dir = Path(args.image_dir).expanduser().resolve()
        ocr_langs = [x.strip() for x in args.ocr_langs.split(",") if x.strip()]
        parsed_questions.extend(
            parse_images_with_ocr_and_llm(
                image_dir=image_dir,
                provider=args.ocr_provider,
                ocr_langs=ocr_langs,
                recursive=not args.ocr_non_recursive,
            )
        )

    if not args.input and not args.image_dir:
        print("Provide at least one source: --input and/or --image-dir", file=sys.stderr)
        return 1

    if not parsed_questions:
        print("No valid questions found from text/OCR inputs.", file=sys.stderr)
        return 1

    enriched = enrich_questions(parsed_questions, enable_llm=args.enable_llm)
    write_output_json(output_path, enriched)

    if args.write_db:
        db_url = args.database_url or os.getenv("DATABASE_URL", "")
        inserted, skipped_duplicates = write_to_database(enriched, database_url=db_url)
        print(f"DB write complete. inserted={inserted}, skipped_duplicates={skipped_duplicates}")

    print(f"Loaded env file: {env_path}")
    print(f"Parsed {len(parsed_questions)} questions.")
    print(f"Output written to: {output_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
