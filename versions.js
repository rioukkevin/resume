// Every CV, grouped by generation. Shared by index.html (home) and export.html.
//   key:     id used in the home URL (?v=<key>) and in export.sh
//   variant: V1 only — maps to variants/<variant>.<lang>.json (null = content*.json)
//   custom:  the CV reads its title and skills from the URL (see CUSTOM_PARAMS in index.html)
//   design:  V2+ only — alternative design in v<N>/<design>/ (null = v<N>/index.html)
// All designs of one generation render the same v<N>/content.<lang>.json
window.CV_GROUPS = [
  {
    id: 'v3',
    label: { en: 'V3', fr: 'V3' },
    items: [
      { key: 'v3',        design: null, label: { en: 'Classic', fr: 'Classique' } },
      // Same page as v3; the home forwards its title/skills URL params to it, and prints instead of a stored PDF
      { key: 'v3-custom', design: null, custom: true, label: { en: 'Classic · customisable', fr: 'Classique · personnalisable' } },
    ],
  },
  {
    id: 'v2',
    label: { en: 'V2', fr: 'V2' },
    items: [
      { key: 'v2',      design: null,   label: { en: 'Colourful minimal', fr: 'Minimaliste coloré' } },
      { key: 'v2-ats',  design: 'ats',  label: { en: 'Colourful minimal · ATS', fr: 'Minimaliste coloré · ATS' } },
      { key: 'v2-halo', design: 'halo', label: { en: 'Halo',              fr: 'Halo' } },
    ],
  },
  {
    id: 'v1',
    label: { en: 'V1', fr: 'V1' },
    items: [
      { key: 'v1',              variant: null,              label: { en: 'Frontend Architect',  fr: 'Architecte Frontend' } },
      { key: 'architect',       variant: 'architect',       label: { en: 'Software Architect',  fr: 'Architecte Logiciel' } },
      { key: 'lead-dev',        variant: 'lead-dev',        label: { en: 'Lead Developer',      fr: 'Lead Développeur' } },
      { key: 'fullstack',       variant: 'fullstack',       label: { en: 'Fullstack Developer', fr: 'Développeur Fullstack' } },
      { key: 'ai-orchestrator', variant: 'ai-orchestrator', label: { en: 'AI Orchestrator',     fr: 'Orchestrateur IA' } },
    ],
  },
];

window.CV_LANGS = ['fr', 'en'];

// Flat list (prev/next order), each item knowing its group
window.CV_ITEMS = window.CV_GROUPS.flatMap(g => g.items.map(item => ({ ...item, group: g.id })));

// Page that renders this CV
window.cvSrc = (item, lang) => item.group !== 'v1'
  ? `${item.group}/${item.design ? item.design + '/' : ''}index.html?lang=${lang}`
  : `cv.html?${item.variant ? `v=${item.variant}&` : ''}lang=${lang}`;

// PDF produced by export.sh for this CV
window.cvPdf = (item, lang) => item.group !== 'v1'
  ? `Kevin-RIOU-CV-${item.key}-${lang}.pdf`
  : `Kevin-RIOU-CV-${item.variant ? item.variant + '-' : ''}${lang}.pdf`;
