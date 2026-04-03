-- PostgreSQL schema for a TCF Canada preparation platform.
-- Models CEFR proficiency levels, skill categories, questions, and detailed explanations.

BEGIN;

-- Reference data: CEFR proficiency levels.
CREATE TABLE IF NOT EXISTS proficiency_levels (
    id SMALLSERIAL PRIMARY KEY,
    code VARCHAR(2) NOT NULL UNIQUE CHECK (code IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    label VARCHAR(50) NOT NULL,
    description TEXT
);

-- Reference data: TCF skill categories.
CREATE TABLE IF NOT EXISTS skill_categories (
    id SMALLSERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    label VARCHAR(100) NOT NULL,
    description TEXT
);

-- Main question entity.
CREATE TABLE IF NOT EXISTS questions (
    id BIGSERIAL PRIMARY KEY,
    level_id SMALLINT NOT NULL REFERENCES proficiency_levels(id),
    skill_category_id SMALLINT NOT NULL REFERENCES skill_categories(id),
    question_type VARCHAR(30) NOT NULL,
    prompt TEXT NOT NULL,
    prompt_hash CHAR(64),
    context_text TEXT,
    difficulty SMALLINT CHECK (difficulty BETWEEN 1 AND 10),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Migration-safe support for existing databases created before prompt_hash.
ALTER TABLE questions
    ADD COLUMN IF NOT EXISTS prompt_hash CHAR(64);

-- Optional answer choices for multiple-choice question formats.
CREATE TABLE IF NOT EXISTS question_choices (
    id BIGSERIAL PRIMARY KEY,
    question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
    choice_key VARCHAR(10) NOT NULL,
    choice_text TEXT NOT NULL,
    is_correct BOOLEAN NOT NULL DEFAULT FALSE,
    feedback TEXT,
    position SMALLINT NOT NULL DEFAULT 1,
    UNIQUE (question_id, choice_key),
    UNIQUE (question_id, position)
);

-- Optional high-level explanation per question.
CREATE TABLE IF NOT EXISTS question_explanations (
    question_id BIGINT PRIMARY KEY REFERENCES questions(id) ON DELETE CASCADE,
    general_explanation TEXT,
    test_taking_tip TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Reusable grammar taxonomy.
CREATE TABLE IF NOT EXISTS grammar_topics (
    id BIGSERIAL PRIMARY KEY,
    slug VARCHAR(100) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    description TEXT
);

-- General French grammar encyclopedia.
CREATE TABLE IF NOT EXISTS grammar_library (
    id BIGSERIAL PRIMARY KEY,
    slug VARCHAR(120) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    cefr_min_code VARCHAR(2) CHECK (cefr_min_code IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    cefr_max_code VARCHAR(2) CHECK (cefr_max_code IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    summary TEXT NOT NULL,
    rule_details TEXT,
    common_errors TEXT,
    examples JSONB NOT NULL DEFAULT '[]'::jsonb,
    tags JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (
        cefr_min_code IS NULL
        OR cefr_max_code IS NULL
        OR position(cefr_min_code in 'A1A2B1B2C1C2') <= position(cefr_max_code in 'A1A2B1B2C1C2')
    )
);

-- Detailed grammar notes tied to each question.
CREATE TABLE IF NOT EXISTS question_grammar_explanations (
    id BIGSERIAL PRIMARY KEY,
    question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
    grammar_topic_id BIGINT REFERENCES grammar_topics(id) ON DELETE SET NULL,
    grammar_library_id BIGINT REFERENCES grammar_library(id) ON DELETE SET NULL,
    title VARCHAR(200) NOT NULL,
    explanation TEXT NOT NULL,
    example_sentence TEXT,
    position SMALLINT NOT NULL DEFAULT 1,
    UNIQUE (question_id, position)
);

-- Detailed vocabulary notes tied to each question.
CREATE TABLE IF NOT EXISTS question_vocabulary_explanations (
    id BIGSERIAL PRIMARY KEY,
    question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
    term VARCHAR(200) NOT NULL,
    part_of_speech VARCHAR(40),
    cefr_code VARCHAR(2) CHECK (cefr_code IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
    meaning_en TEXT,
    meaning_fr TEXT,
    usage_note TEXT,
    example_sentence TEXT,
    position SMALLINT NOT NULL DEFAULT 1,
    UNIQUE (question_id, term, position)
);

-- Useful indexes for common filtering patterns.
CREATE INDEX IF NOT EXISTS idx_questions_level_skill
    ON questions (level_id, skill_category_id);

CREATE INDEX IF NOT EXISTS idx_questions_type
    ON questions (question_type);

CREATE UNIQUE INDEX IF NOT EXISTS uq_questions_prompt_hash
    ON questions (prompt_hash)
    WHERE prompt_hash IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_question_grammar_question
    ON question_grammar_explanations (question_id);

CREATE INDEX IF NOT EXISTS idx_question_grammar_library
    ON question_grammar_explanations (grammar_library_id);

CREATE INDEX IF NOT EXISTS idx_grammar_library_cefr
    ON grammar_library (cefr_min_code, cefr_max_code);

CREATE INDEX IF NOT EXISTS idx_question_vocabulary_question
    ON question_vocabulary_explanations (question_id);

-- Seed CEFR levels.
INSERT INTO proficiency_levels (code, label, description)
VALUES
    ('A1', 'Beginner', 'Can understand and use familiar everyday expressions.'),
    ('A2', 'Elementary', 'Can communicate in simple and routine tasks.'),
    ('B1', 'Intermediate', 'Can deal with most situations while traveling.'),
    ('B2', 'Upper Intermediate', 'Can interact with fluency and spontaneity.'),
    ('C1', 'Advanced', 'Can use language flexibly and effectively.'),
    ('C2', 'Mastery', 'Can understand virtually everything heard or read.')
ON CONFLICT (code) DO NOTHING;

-- Seed core TCF categories.
INSERT INTO skill_categories (code, label, description)
VALUES
    ('LISTENING', 'Listening', 'Comprehension orale tasks.'),
    ('READING', 'Reading', 'Comprehension ecrite tasks.'),
    ('SPEAKING', 'Speaking', 'Expression orale tasks.'),
    ('WRITING', 'Writing', 'Expression ecrite tasks.'),
    ('GRAMMAR', 'Grammar', 'Language structure and syntax questions.'),
    ('VOCABULARY', 'Vocabulary', 'Lexical knowledge and usage questions.')
ON CONFLICT (code) DO NOTHING;

-- View 1: Full question bundle for frontend consumption.
-- Aggregates choices, grammar notes, and vocabulary notes into one JSONB field.
CREATE OR REPLACE VIEW view_full_question_bundle AS
SELECT
    q.id AS question_id,
    pl.code AS proficiency_level,
    sc.code AS skill_category,
    q.question_type,
    q.prompt,
    q.context_text,
    q.difficulty,
    q.is_active,
    qe.general_explanation,
    qe.test_taking_tip,
    jsonb_build_object(
        'choices', COALESCE(choice_data.choices, '[]'::jsonb),
        'grammar_notes', COALESCE(grammar_data.grammar_notes, '[]'::jsonb),
        'vocabulary_notes', COALESCE(vocab_data.vocabulary_notes, '[]'::jsonb)
    ) AS detail_bundle
FROM questions q
INNER JOIN proficiency_levels pl ON pl.id = q.level_id
INNER JOIN skill_categories sc ON sc.id = q.skill_category_id
LEFT JOIN question_explanations qe ON qe.question_id = q.id
LEFT JOIN LATERAL (
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', qc.id,
            'choice_key', qc.choice_key,
            'choice_text', qc.choice_text,
            'is_correct', qc.is_correct,
            'feedback', qc.feedback,
            'position', qc.position
        )
        ORDER BY qc.position
    ) AS choices
    FROM question_choices qc
    WHERE qc.question_id = q.id
) AS choice_data ON TRUE
LEFT JOIN LATERAL (
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', qge.id,
            'title', qge.title,
            'explanation', qge.explanation,
            'example_sentence', qge.example_sentence,
            'position', qge.position,
            'grammar_library', CASE
                WHEN gl.id IS NULL THEN NULL
                ELSE jsonb_build_object(
                    'id', gl.id,
                    'slug', gl.slug,
                    'title', gl.title,
                    'cefr_min_code', gl.cefr_min_code,
                    'cefr_max_code', gl.cefr_max_code
                )
            END,
            'grammar_topic', CASE
                WHEN gt.id IS NULL THEN NULL
                ELSE jsonb_build_object(
                    'id', gt.id,
                    'slug', gt.slug,
                    'title', gt.title
                )
            END
        )
        ORDER BY qge.position
    ) AS grammar_notes
    FROM question_grammar_explanations qge
    LEFT JOIN grammar_topics gt ON gt.id = qge.grammar_topic_id
    LEFT JOIN grammar_library gl ON gl.id = qge.grammar_library_id
    WHERE qge.question_id = q.id
) AS grammar_data ON TRUE
LEFT JOIN LATERAL (
    SELECT jsonb_agg(
        jsonb_build_object(
            'id', qve.id,
            'term', qve.term,
            'part_of_speech', qve.part_of_speech,
            'cefr_code', qve.cefr_code,
            'meaning_en', qve.meaning_en,
            'meaning_fr', qve.meaning_fr,
            'usage_note', qve.usage_note,
            'example_sentence', qve.example_sentence,
            'position', qve.position
        )
        ORDER BY qve.position
    ) AS vocabulary_notes
    FROM question_vocabulary_explanations qve
    WHERE qve.question_id = q.id
) AS vocab_data ON TRUE;

-- View 2: Learning progress summary by level and skill category.
CREATE OR REPLACE VIEW view_learning_progress_summary AS
SELECT
    pl.code AS proficiency_level,
    sc.code AS skill_category,
    sc.label AS skill_category_label,
    COUNT(q.id) AS total_questions
FROM proficiency_levels pl
CROSS JOIN skill_categories sc
LEFT JOIN questions q
    ON q.level_id = pl.id
   AND q.skill_category_id = sc.id
GROUP BY pl.code, sc.code, sc.label
ORDER BY pl.code, sc.code;

-- ------------------------------------------------------------
-- Test queries
-- ------------------------------------------------------------
-- 1) Randomly pick 5 B2 reading questions.
-- SELECT *
-- FROM view_full_question_bundle
-- WHERE proficiency_level = 'B2'
--   AND skill_category = 'READING'
-- ORDER BY random()
-- LIMIT 5;

-- 2) Get one question and all associated vocabulary notes.
-- SELECT
--     q.id AS question_id,
--     q.prompt,
--     jsonb_agg(
--         jsonb_build_object(
--             'term', qve.term,
--             'meaning_en', qve.meaning_en,
--             'meaning_fr', qve.meaning_fr,
--             'usage_note', qve.usage_note,
--             'example_sentence', qve.example_sentence,
--             'position', qve.position
--         )
--         ORDER BY qve.position
--     ) AS vocabulary_notes
-- FROM questions q
-- LEFT JOIN question_vocabulary_explanations qve ON qve.question_id = q.id
-- WHERE q.id = 1
-- GROUP BY q.id, q.prompt;

-- 3) Count A1 question distribution across skill categories.
-- SELECT
--     skill_category,
--     skill_category_label,
--     total_questions
-- FROM view_learning_progress_summary
-- WHERE proficiency_level = 'A1'
-- ORDER BY skill_category;

COMMIT;
