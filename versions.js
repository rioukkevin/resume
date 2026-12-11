// Single list of CV versions, shared by index.html (home) and export.html.
// `v: null` is the default CV (content*.json); others map to variants/<v>.<lang>.json.
window.CV_VERSIONS = [
  { v: null,              label: { en: 'Frontend Architect',  fr: 'Architecte Frontend' } },
  { v: 'architect',       label: { en: 'Software Architect',  fr: 'Architecte Logiciel' } },
  { v: 'lead-dev',        label: { en: 'Lead Developer',      fr: 'Lead Développeur' } },
  { v: 'fullstack',       label: { en: 'Fullstack Developer', fr: 'Développeur Fullstack' } },
  { v: 'ai-orchestrator', label: { en: 'AI Orchestrator',     fr: 'Orchestrateur IA' } },
];

window.CV_LANGS = ['fr', 'en'];

// Query string understood by cv.html
window.cvQuery = (v, lang) => '?' + (v ? `v=${v}&` : '') + `lang=${lang}`;

// PDF produced by export.sh for this version
window.cvPdf = (v, lang) => `Kevin-RIOU-CV-${v ? v + '-' : ''}${lang}.pdf`;
