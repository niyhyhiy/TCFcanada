import { StatItem } from '@/lib/types';

type Props = {
  stats: StatItem[];
  activeLevel?: string;
  activeSkill?: string;
};

export function SlicingGrid({ stats, activeLevel, activeSkill }: Props) {
  const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  const skills = Array.from(new Set(stats.map((x) => x.skill_category))).sort();

  const map = new Map<string, number>();
  for (const s of stats) {
    map.set(`${s.proficiency_level}:${s.skill_category}`, s.total_questions);
  }

  return (
    <section className="rounded-2xl border border-stroke bg-panel/80 p-5 shadow-soft">
      <div className="mb-4 flex items-center justify-between">
        <h2 className="text-sm font-semibold tracking-[0.18em] text-zinc-400">
          LEARNING SLICES
        </h2>
        <span className="text-xs text-zinc-500">Level x Skill Coverage</span>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full border-separate border-spacing-1 text-sm">
          <thead>
            <tr>
              <th className="p-2 text-left text-zinc-500">Level</th>
              {skills.map((skill) => (
                <th key={skill} className="p-2 text-left text-zinc-500">
                  {skill}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {levels.map((level) => (
              <tr key={level}>
                <td className="rounded-md bg-panelSoft px-3 py-2 font-medium text-zinc-200">
                  {level}
                </td>
                {skills.map((skill) => {
                  const val = map.get(`${level}:${skill}`) ?? 0;
                  const isActive =
                    level === activeLevel || skill === activeSkill;
                  return (
                    <td
                      key={`${level}-${skill}`}
                      className={`rounded-md border px-3 py-2 transition ${
                        isActive
                          ? 'border-glow bg-zinc-900 text-zinc-100 shadow-glow'
                          : 'border-stroke bg-panelSoft text-zinc-300'
                      }`}
                    >
                      <div className="flex items-center justify-between gap-3">
                        <span className="text-xs text-zinc-500">{skill}</span>
                        <span className="font-semibold">{val}</span>
                      </div>
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
