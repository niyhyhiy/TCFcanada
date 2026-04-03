import { QuestionCard } from '@/components/QuestionCard';
import { SlicingGrid } from '@/components/SlicingGrid';
import { fetchQuestions, fetchStats } from '@/lib/api';

export default async function HomePage() {
  const [stats, questions] = await Promise.all([
    fetchStats(),
    fetchQuestions({ limit: 8, randomize: true }),
  ]);

  return (
    <main className="min-h-screen bg-[radial-gradient(circle_at_top_right,#1d1f27_0%,#09090b_45%,#040405_100%)] px-6 py-10 md:px-10">
      <div className="mx-auto max-w-7xl space-y-8">
        <header className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-xs tracking-[0.22em] text-zinc-500">
              TCF CANADA
            </p>
            <h1 className="mt-2 text-3xl font-semibold text-zinc-100 md:text-4xl">
              Pure Dark Learning Console
            </h1>
            <p className="mt-3 max-w-2xl text-sm text-zinc-400">
              Real-time slicing by proficiency and skill. Click options to
              simulate exam flow and reveal grammar/vocabulary diagnostics.
            </p>
          </div>
          <span className="rounded-full border border-zinc-700 bg-zinc-900/70 px-4 py-2 text-xs tracking-[0.16em] text-zinc-400">
            NEXT + FASTAPI PROTOTYPE
          </span>
        </header>

        <SlicingGrid stats={stats} />

        <section className="grid gap-5 md:grid-cols-2">
          {questions.map((question) => (
            <QuestionCard key={question.question_id} data={question} />
          ))}
        </section>
      </div>
    </main>
  );
}
