import { describe, expect, it } from 'vitest';

import { deletionPage } from '../src/account_page.js';

describe('deletionPage', () => {
  it('explains both ways and links the contact', () => {
    const html = deletionPage('soporte@example.com');
    expect(html).toContain('Borrar cuenta');
    expect(html).toContain('Delete account');
    expect(html).toContain('mailto:soporte@example.com?subject=');
  });

  it('never prints something that is not an email', () => {
    const html = deletionPage('<script>alert(1)</script>');
    expect(html).not.toContain('<script>alert');
    expect(html).toContain('contacto por definir');
  });
});
