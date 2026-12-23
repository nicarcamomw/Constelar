/** What the public pages (account deletion, privacy) share. */

export const PAGE_STYLE = `  body { margin: 0; font: 16px/1.55 system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
         background: #04060d; color: #e8ecff; }
  main { max-width: 680px; margin: 0 auto; padding: 40px 22px 64px; }
  h1 { font-size: 28px; margin: 0 0 4px; }
  h2 { font-size: 19px; margin: 34px 0 8px; color: #ffb547; }
  .sub { color: #9aa3c7; margin: 0 0 24px; }
  .card { background: #0d1224; border: 1px solid #1f2747; border-radius: 16px; padding: 18px 20px; margin: 14px 0; }
  ol, ul { padding-left: 22px; } li { margin: 6px 0; }
  .btn { display: inline-block; margin-top: 6px; padding: 10px 16px; border-radius: 999px;
         background: #ffb547; color: #1a0d10; font-weight: 700; text-decoration: none; }
  .muted { color: #9aa3c7; font-size: 14px; }
  hr { border: 0; border-top: 1px solid #1f2747; margin: 40px 0; }
`;

/** The contact as given, or null when it isn't an email. */
export function contactEmail(contact: string): string | null {
  const c = contact.trim();
  return /^[^\s@<>"]+@[^\s@<>"]+\.[^\s@<>"]+$/.test(c) ? c : null;
}
