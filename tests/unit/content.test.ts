import { describe, expect, it } from 'vitest';
import { curriculum, PUBLISHED_WEEKS, TOTAL_WEEKS } from '../../src/data/curriculum';
import { references, ALLOWED_REFERENCE_HOSTS } from '../../src/data/references';
import { lessons, lessonById } from '../../src/data/lessons';
import { activities, activityById } from '../../src/data/activities';
import { healthGuides, EMERGENCY_SIGNS } from '../../src/data/health';
import { skillById } from '../../src/data/skills';

describe('curriculum content', () => {
  it('has 52 weeks with weeks 1–20 published', () => {
    expect(curriculum).toHaveLength(TOTAL_WEEKS);
    expect(PUBLISHED_WEEKS).toBeGreaterThanOrEqual(20);
    expect(curriculum.filter((w) => w.status === 'published').map((w) => w.week)).toEqual(
      Array.from({ length: PUBLISHED_WEEKS }, (_, i) => i + 1),
    );
    curriculum.forEach((w, i) => expect(w.week).toBe(i + 1));
  });
  it('every reference id resolves to an allowed, https source', () => {
    const ids = [...curriculum.flatMap((w) => w.references), ...lessons.flatMap((l) => l.references), ...healthGuides.flatMap((g) => g.references),
      ...curriculum.flatMap((w) => w.skill?.videoReferences ?? [])];
    for (const id of ids) {
      const r = references[id];
      expect(r, id).toBeDefined();
      const u = new URL(r.url);
      expect(u.protocol).toBe('https:');
      expect(ALLOWED_REFERENCE_HOSTS).toContain(u.hostname);
    }
  });
  it('weeks only link to lessons, activities and skills that exist', () => {
    for (const w of curriculum) {
      w.lessonIds.forEach((id) => expect(lessonById[id], id).toBeDefined());
      w.activityIds.forEach((id) => expect(activityById[id], id).toBeDefined());
      if (w.skill) expect(skillById[w.skill.skillId], w.skill.skillId).toBeDefined();
    }
  });
  it('published weeks include urgent signs and activities have safety notes', () => {
    for (const w of curriculum.filter((x) => x.status === 'published')) expect(w.challenge?.urgentSigns.length).toBeGreaterThan(0);
    for (const a of activities) expect(a.safety.length).toBeGreaterThan(0);
  });
  it('health center covers the required topics and emergency signs', () => {
    const t = healthGuides.map((g) => g.title.toLowerCase()).join(' ');
    for (const k of ['gas', 'constipation', 'dyschezia', 'reflux', 'hiccups', 'crying', 'feeding', 'sleep']) expect(t).toContain(k);
    expect(EMERGENCY_SIGNS.join(' ')).toMatch(/100\.4/);
  });
});
