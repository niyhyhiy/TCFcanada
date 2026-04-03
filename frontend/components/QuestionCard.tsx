'use client';

import Image from 'next/image';
import { useMemo, useState } from 'react';

import { QuestionBundle } from '@/lib/types';

type Props = {
  data: QuestionBundle;
};

export function QuestionCard({ data }: Props) {
  const [selected, setSelected] = useState<string | null>(null);
  const [showExplain, setShowExplain] = useState(false);

  const result = useMemo(() => {
    if (!selected) return null;
    const hit = data.detail_bundle.choices.find(
      (c) => c.choice_key === selected,
    );
    return hit?.is_correct ? 'correct' : 'wrong';
  }, [data.detail_bundle.choices, selected]);

  return (
    <article className="rounded-2xl border border-stroke bg-panel p-6 shadow-soft">
      <div className="mb-4 flex items-start justify-between gap-4">
        <div>
          <p className="text-xs tracking-[0.2em] text-zinc-500">
            {data.proficiency_level} / {data.skill_category}
          </p>
          <h3 className="mt-2 text-lg font-semibold text-zinc-100">
            {data.prompt}
          </h3>
          {data.context_text ? (
            <p className="mt-2 text-sm text-zinc-400">{data.context_text}</p>
          ) : null}
        </div>
        <span className="rounded-full border border-zinc-700 px-3 py-1 text-xs text-zinc-300">
          {data.question_type}
        </span>
      </div>

      {data.detail_bundle.image_url ? (
        <div className="relative mb-4 h-52 w-full overflow-hidden rounded-xl border border-zinc-800">
          <Image
            src={data.detail_bundle.image_url}
            alt="Question visual"
            fill
            className="object-cover"
          />
        </div>
      ) : null}

      <div className="grid gap-2">
        {data.detail_bundle.choices.map((choice) => {
          const picked = selected === choice.choice_key;
          return (
            <button
              key={choice.choice_key}
              onClick={() => setSelected(choice.choice_key)}
              className={`rounded-lg border px-4 py-3 text-left transition ${
                picked
                  ? 'border-glow bg-zinc-900 text-zinc-100'
                  : 'border-zinc-800 bg-zinc-950 text-zinc-300 hover:border-zinc-600'
              }`}
            >
              <span className="mr-2 text-zinc-500">{choice.choice_key}.</span>
              {choice.choice_text}
            </button>
          );
        })}
      </div>

      {result ? (
        <p
          className={`mt-4 text-sm font-medium ${result === 'correct' ? 'text-accent' : 'text-red-400'}`}
        >
          {result === 'correct' ? 'Correct answer.' : 'Try again.'}
        </p>
      ) : null}

      <button
        onClick={() => setShowExplain((v) => !v)}
        className="mt-5 rounded-md border border-zinc-700 px-3 py-2 text-sm text-zinc-300 hover:border-zinc-500"
      >
        {showExplain ? 'Hide Explanation' : 'Show Explanation'}
      </button>

      {showExplain ? (
        <div className="mt-4 space-y-4 border-t border-zinc-800 pt-4">
          {data.general_explanation ? (
            <p className="text-sm text-zinc-300">{data.general_explanation}</p>
          ) : null}

          <div>
            <h4 className="mb-2 text-xs tracking-[0.16em] text-zinc-500">
              GRAMMAR NOTES
            </h4>
            <ul className="space-y-2 text-sm text-zinc-300">
              {data.detail_bundle.grammar_notes.map((g, idx) => (
                <li
                  key={`${g.title}-${idx}`}
                  className="rounded-md border border-zinc-800 bg-zinc-950 p-3"
                >
                  <p className="font-medium text-zinc-100">{g.title}</p>
                  <p className="mt-1">{g.explanation}</p>
                  {g.example_sentence ? (
                    <p className="mt-1 text-zinc-500">
                      Ex: {g.example_sentence}
                    </p>
                  ) : null}
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h4 className="mb-2 text-xs tracking-[0.16em] text-zinc-500">
              VOCABULARY NOTES
            </h4>
            <ul className="space-y-2 text-sm text-zinc-300">
              {data.detail_bundle.vocabulary_notes.map((v, idx) => (
                <li
                  key={`${v.term}-${idx}`}
                  className="rounded-md border border-zinc-800 bg-zinc-950 p-3"
                >
                  <p className="font-medium text-zinc-100">{v.term}</p>
                  {v.meaning_fr ? <p>{v.meaning_fr}</p> : null}
                  {v.meaning_en ? (
                    <p className="text-zinc-500">EN: {v.meaning_en}</p>
                  ) : null}
                  {v.example_sentence ? (
                    <p className="mt-1 text-zinc-500">
                      Ex: {v.example_sentence}
                    </p>
                  ) : null}
                </li>
              ))}
            </ul>
          </div>
        </div>
      ) : null}
    </article>
  );
}
