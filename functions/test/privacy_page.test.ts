import { describe, expect, it } from 'vitest';

import { deletionPage } from '../src/account_page.js';
import { privacyPage } from '../src/privacy_page.js';

describe('privacyPage', () => {
  const html = privacyPage('soporte@example.com');

  it('says it in both languages, with the contact and the way to delete', () => {
    expect(html).toContain('Política de privacidad');
    expect(html).toContain('id="en"');
    expect(html.match(/mailto:soporte@example\.com/g)).toHaveLength(2);
    expect(html.match(/href="\/cuenta"/g)).toHaveLength(2);
  });

  it('names everyone who receives something', () => {
    for (const who of ['Google', 'Crashlytics', 'IGDB', 'TMDB', 'OMDb', 'YouTube', 'Play Integrity']) {
      expect(html.split(who).length, who).toBeGreaterThan(2);
    }
  });

  it('has the same sections in both languages', () => {
    const [es, en] = html.split('<section id="en"');
    const count = (s: string, tag: string) => s.split(tag).length;
    for (const tag of ['<h2>', '<li>', '<p>', '<div class="card">']) expect(count(en, tag), tag).toBe(count(es, tag));
  });

  it('never prints something that is not an email', () => {
    const bad = privacyPage('<script>alert(1)</script>');
    expect(bad).not.toContain('<script>');
    expect(bad).toContain('contacto por definir');
  });

  it('sends to where things are in the app', () => {
    expect(html).toContain('Perfil → Ajustes → Traer y respaldar');
    expect(html).toContain('Perfil → Ajustes → Cuenta → Borrar cuenta');
    expect(html).toContain('Profile → Settings → Import and back up');
    expect(html).toContain('Profile → Settings → Account → Delete account');
  });

  it('is linked from the deletion page', () => {
    expect(deletionPage('')).toContain('/cuenta/privacidad');
  });
});
