// GET /api/pdf?lang=fr&title=…&skills=Category:a,b&skills=…
// Renders the V3 CV with the same URL parameters as v3/index.html and returns it as a PDF download.
import chromium from '@sparticuz/chromium';
import puppeteer from 'puppeteer-core';

// Deployment and preview URLs sit behind Vercel SSO, so the page is always loaded from a public domain.
const PUBLIC_HOSTS = ['resume.riou.pro', 'cv.nare.li'];
const DEFAULT_ORIGIN = 'https://resume.riou.pro';
const LANGS = ['fr', 'en'];
const LIMITS = { title: 120, skillLines: 10, skillLine: 300 };
const LOCAL_CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

// Only the parameters the CV understands, trimmed and size-capped
function cvParams(input) {
  const lang = LANGS.includes(input.get('lang')) ? input.get('lang') : 'fr';
  const title = (input.get('title') || '').trim().slice(0, LIMITS.title);
  const skills = input.getAll('skills').map(s => s.trim().slice(0, LIMITS.skillLine)).filter(Boolean).slice(0, LIMITS.skillLines);
  const out = new URLSearchParams({ lang });
  if (title) out.set('title', title);
  skills.forEach(s => out.append('skills', s));
  return { lang, title, query: out };
}

function originFor(req) {
  if (process.env.CV_ORIGIN) return process.env.CV_ORIGIN;   // local testing, e.g. http://localhost:8780
  const host = (req.headers['x-forwarded-host'] || req.headers.host || '').split(',')[0].trim();
  return PUBLIC_HOSTS.includes(host) ? `https://${host}` : DEFAULT_ORIGIN;
}

// Kevin-RIOU-CV-Developpeur-Frontend-Senior-fr.pdf
function fileName(lang, title) {
  const slug = title.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^A-Za-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 60);
  return `Kevin-RIOU-CV${slug ? `-${slug}` : ''}-${lang}.pdf`;
}

async function launch() {
  if (process.platform === 'linux') {
    return puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: true });
  }
  return puppeteer.launch({ executablePath: process.env.CHROME_PATH || LOCAL_CHROME, headless: true });
}

export async function renderPdf(url) {
  const browser = await launch();
  try {
    const page = await browser.newPage();
    await page.goto(url, { waitUntil: 'networkidle0', timeout: 30000 });
    // v3/index.html sets data-fit once fonts, logos and layout are ready
    await page.waitForFunction(() => document.documentElement.dataset.fit !== 'pending', { timeout: 20000 });
    const fit = await page.evaluate(() => document.documentElement.dataset.fit);
    const pdf = await page.pdf({ preferCSSPageSize: true, printBackground: true });
    return { pdf, fit };
  } finally {
    await browser.close();
  }
}

export default async function handler(req, res) {
  const { lang, title, query } = cvParams(new URL(req.url, 'http://localhost').searchParams);
  const url = `${originFor(req)}/v3/index.html?${query}`;
  try {
    const { pdf, fit } = await renderPdf(url);
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="${fileName(lang, title)}"`);
    res.setHeader('Cache-Control', 'public, max-age=0, s-maxage=3600');
    res.setHeader('X-CV-Fit', fit);   // "ok", or how far the content runs past one page
    res.status(200).send(Buffer.from(pdf));
  } catch (err) {
    res.status(500).json({ error: 'PDF generation failed', detail: err.message });
  }
}
