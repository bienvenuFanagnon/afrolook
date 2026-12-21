'use strict';
// Pages publiques, en français ou en anglais (rc.lang). Chaque fonction renvoie { title, description, path, alternates, body, ld?, active } ;
// le routeur l'enveloppe avec le gabarit.

const C = require('./components');
const coupon = require('../shared/coupon');
const labels = require('../shared/labels');
const { esc, fr, dateLongue, dateCourte } = require('../util/format');
const { isoWeek } = require('../jobs/helpers');
const { summarize } = require('../engine/bilan');
const { summarizeCoupons } = require('../jobs/coupons');
const { isFragile } = require('../engine/fragility');
const buzz = require('../push/buzz');
const CL_MIN = require('../engine/couponLearn').MIN_N;
const { unpack: unpackMatrix } = require('../engine/matrixStore');

const { matchCard, crest, adSlot, mobRect, tagSlot, adResponsive, aflCard, partnerCard, channelBanner, listWithAds, listEnd, sideColumn, timeEl, pct, colon, leagueName, pickLabel, betLabel, famLabel } = C;

const FAMILLES_ORDRE = ['Résultat', 'Buts', 'Mi-temps', 'Handicap', 'Score', 'Corners', 'Tirs', 'Cartons & fautes', 'Joueurs', 'Spéciaux'];
const lvlClass = (p) => (p >= 75 ? 's' : p >= 60 ? 'e' : 'r');
const FIAB_CLS = { haute: 'g', moyenne: 'y', faible: 'r' };

/** Adresses de la même page dans les deux langues (hreflang, bouton de langue). */
const alts = (rc, name, arg) => ({ fr: rc.pathIn('fr', name, arg), en: rc.pathIn('en', name, arg) });
const titleOf = (m) => `${m.domicile.nomCourt} – ${m.exterieur.nomCourt}`;

/** Les 3 pronostics les plus confiants parmi les matchs à venir (hors confiance basse). */
function topFlash(matches) {
  return matches.filter((m) => m.statut === 'prevu' && m.prono && m.prono.visible !== false && !m.prono.principal.basseConfiance && !isFragile(m))
    .sort((a, b) => b.prono.principal.confiance - a.prono.principal.confiance).slice(0, 3);
}

function flashBlock(rc, matches) {
  const top = topFlash(matches);
  if (!top.length) return '';
  return `<div class="lbl">${rc.t.flash}</div><div class="top3">${top.map((m) => `<a class="t3" href="${rc.u('match', m)}"><div><small>${timeEl(rc, m.coupDEnvoi)} · ${esc(leagueName(rc, m))}</small><b>${esc(titleOf(m))}</b></div><div class="pk">${esc(pickLabel(rc, m))}<span class="num">${pct(rc, m.prono.principal.confiance)}</span></div><span class="more">${rc.t.moreDetails} <i aria-hidden="true">›</i></span></a>`).join('')}</div>`;
}

/** Liste de cartes groupées par jour quand elle couvre plusieurs jours. */
function groupedCards(rc, matches, insert, afterAd) {
  const multi = new Set(matches.map((m) => m.jour)).size > 1;
  // l'intitulé du jour voyage avec sa première carte : les pubs s'insèrent entre les cartes, jamais entre un titre et son match
  const cards = matches.map((m, i) => (multi && (i === 0 || matches[i - 1].jour !== m.jour) ? `<h2 class="dayh">${esc(dateLongue(m.jour + 'T12:00:00Z', rc.lang))}</h2>` : '') + matchCard(rc, m));
  if (insert) cards.splice(Math.min(4, cards.length), 0, insert);
  return listWithAds(rc, cards, afterAd);
}

/** Un bilan n'est mis en avant que s'il est bon : assez de pronostics et un taux qui rassure. La page Bilan, elle, reste toujours complète. */
const BILAN_MIN_N = 30, BILAN_MIN_RATE = 55;
const bilanGood = (b) => !!(b && b.taux != null && b.n >= BILAN_MIN_N && b.taux >= BILAN_MIN_RATE);

/** En-tête de l'accueil : le bilan en grand, pour donner confiance dès l'arrivée. */
function bilanHero(rc, b) {
  if (!bilanGood(b)) return '';
  const t = rc.t;
  return `<a class="bhero" href="${rc.u('bilan')}"><span class="big num">${pct(rc, b.taux)}</span><span class="bht"><b>${t.bilanHeroT}</b><small>${esc(t.bilanBox(b.taux, b.n))}</small></span><i aria-hidden="true">→</i></a>`;
}

const bilanBox = (rc, b) => (b && b.taux != null ? `<div class="box bil"><div class="big num">${pct(rc, b.taux)}</div><div><p>${rc.t.bilanBox(b.taux, b.n)}</p><a href="${rc.u('bilan')}">${rc.t.seeBilan}</a></div></div>` : '');
const emptyDay = (rc) => `<div class="box"><p><b>${rc.t.emptyDayB}</b></p><p class="note" style="margin-top:6px">${rc.t.emptyDayP}</p></div>`;

/** Accueil : pronos du jour (ou des prochains jours s'il n'y a rien aujourd'hui). */
/** Coupons flash : les coupons prêts à l'emploi, mis en avant sur l'accueil. */
/** Titres d'actualité de la langue de la page d'abord, puis de l'autre langue ; jamais deux articles du même titre. */
function pickNews(rc, items, n, teamIds) {
  let list = items || [];
  if (teamIds) list = list.filter((x) => (x.teamIds || []).some((id) => teamIds.includes(id)));
  const seen = new Set();
  list = list.filter((x) => { const k = x.titre.toLowerCase().slice(0, 60); if (seen.has(k)) return false; seen.add(k); return true; });
  const same = list.filter((x) => x.lang === rc.lang), other = list.filter((x) => x.lang !== rc.lang);
  return same.concat(other).slice(0, n);
}

/** Page de détail d'une actu sur notre site (/actus/info-{id}) : l'article d'origine y est cité, avec sa source et son lien. */
/** Cote équivalente d'un coupon (1 / probabilité), formatée dans la langue de la page ; vide si la probabilité est inconnue. */
const oddsOf = (rc, prob) => { const o = coupon.fairOdds(prob); return o ? coupon.formatOdds(o, rc.lang) : ''; };

/** Nombre de lectures d'une actu, abrégé (1 250 → 1,2 k) ; vide s'il n'y en a pas encore. */
const readsTag = (rc, x) => {
  const n = Number(x && x.vues) || 0;
  if (n < 1) return '';
  const v = n >= 1000 ? `${(Math.floor(n / 100) / 10).toString().replace('.', rc.lang === 'en' ? '.' : ',')}\u00a0k` : String(n);
  return ` · 👁 ${v}`;
};
const storyPath = (rc, x) => rc.u('article', { slug: `info-${x.id}` });

const newsLink = (rc, x) => {
  const thumb = x.image ? `<span class="nwi${x.video ? ' vid' : ''}"><img src="${esc(x.image)}" alt="" width="72" height="72" loading="lazy" decoding="async" referrerpolicy="no-referrer"></span>` : '';
  return `<a class="nw${x.image ? ' has' : ''}" href="${storyPath(rc, x)}">${thumb}<span class="nwt"><small>${x.video ? '▶ ' : ''}${esc(x.source)} · ${esc(timeAgo(rc, x.date))}${readsTag(rc, x)}</small><span>${esc(x.titre)}</span></span></a>`;
};

function timeAgo(rc, iso) {
  const h = Math.max(0, Math.round((new Date(rc.now).getTime() - new Date(iso).getTime()) / 3600e3));
  return h < 1 ? rc.t.newsNow : h < 24 ? rc.t.newsHours(h) : rc.t.newsDays(Math.round(h / 24));
}

/**
 * Accueil : deux actus (cartes avec miniature, hauteur contrôlée) juste après les coupons flash, sans pub entre elles.
 * Chaque carte renvoie vers le site d'origine.
 */
function newsList(rc, list, recap) {
  const ext = (list || []).slice(0, recap ? 1 : 2);
  if (!ext.length && !recap) return '';
  // deux éléments au plus : notre dernier « point foot » (s'il existe) puis une actu, sans pub entre eux
  const cards = (recap ? [recapCard(rc, recap)] : []).concat(ext.map((x) => newsLink(rc, x)));
  return `<div class="nwb"><div class="lbl">${rc.t.newsTitle}</div><div class="nwv">${cards.join('')}</div>${recap ? `<a class="more-btn" href="${rc.u('news')}">${rc.t.pfSeeAll} <i aria-hidden="true">→</i></a>` : ''}${newsAllBtn(rc)}</div>`;
}

/** Bouton vers la page « Toutes les actus foot ». */
const newsAllBtn = (rc) => `<a class="more-btn" href="${rc.u('newsall')}">${rc.t.newsAllBtn} <i aria-hidden="true">→</i></a>`;

/** Une actu seule, juste après une pub de la liste des matchs. */
const newsOne = (rc, x) => (x ? `<div class="nwv one">${newsLink(rc, x)}</div>` : '');

/** Fin de l'accueil : les autres actus en grand format (grande image, titre large ; deux colonnes sur ordinateur). */
/** Carte en grand format d'une actu (grande image, titre large). */
const newsCard = (rc, x) => {
  const img = x.image ? `<span class="nbi${x.video ? ' vid' : ''}"><img src="${esc(x.image)}" alt="" width="640" height="360" loading="lazy" decoding="async" referrerpolicy="no-referrer"></span>` : '';
  return `<a class="nbc" href="${storyPath(rc, x)}">${img}<span class="nbt"><small>${x.video ? '▶ ' : ''}${esc(x.source)} · ${esc(timeAgo(rc, x.date))}${readsTag(rc, x)}</small><b>${esc(x.titre)}</b></span></a>`;
};
function newsBig(rc, list) {
  if (!list || !list.length) return '';
  return `<div class="nwb nbig"><div class="lbl">${rc.t.newsMore}</div><div class="nbg">${list.map((x) => newsCard(rc, x)).join('')}</div>${newsAllBtn(rc)}</div>`;
}

/** Bloc « Actus foot » des pages coupon et bilan : deux actus et le bouton vers la page de toutes les actus. */
function newsStrip(rc, news) {
  const list = pickNews(rc, news, 2);
  return list.length ? `<div class="nwb"><div class="lbl">${rc.t.newsTitle}</div><div class="nwv">${list.map((x) => newsLink(rc, x)).join('')}</div>${newsAllBtn(rc)}</div>` : '';
}

/** Page « Toutes les actus foot » : toutes les actus gardées, 20 par page, avec une pub au milieu. */
const NEWS_PER_PAGE = 20;
function newsAll(rc, { items, page }) {
  const t = rc.t;
  const list = pickNews(rc, items, 500);
  const pages = Math.max(1, Math.ceil(list.length / NEWS_PER_PAGE));
  const pg = Math.min(Math.max(1, page || 1), pages);
  const part = list.slice((pg - 1) * NEWS_PER_PAGE, pg * NEWS_PER_PAGE);
  const grid = (arr) => (arr.length ? `<div class="nbg">${arr.map((x) => newsCard(rc, x)).join('')}</div>` : '');
  const pager = pages > 1
    ? `<nav class="pgr" aria-label="${esc(t.naPage(pg, pages))}">${pg > 1 ? `<a class="btn sec" href="${rc.u('newsall', pg - 1)}" rel="prev">${t.naPrev}</a>` : '<span></span>'}<span class="note">${t.naPage(pg, pages)}</span>${pg < pages ? `<a class="btn sec" href="${rc.u('newsall', pg + 1)}" rel="next">${t.naNext}</a>` : '<span></span>'}</nav>`
    : '';
  const content = part.length
    ? `${Array.from({ length: Math.ceil(part.length / 3) }, (_, k) => `<div class="nwb nbig">${grid(part.slice(k * 3, k * 3 + 3))}</div>` + (k < Math.ceil(part.length / 3) - 1 ? (k % 2 === 0 ? adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) : mobRect(rc)) : '')).join('')}${pager}`
    : `<div class="box"><p>${t.naEmpty}</p></div>`;
  const body = `<div class="wrap"><nav class="crumb" aria-label="${esc(t.crumb)}"><a href="${rc.u('home')}">${esc(rc.site.nom)}</a> › ${t.newsTitle}</nav><div class="layout"><div class="col"><div class="hero"><h1>${t.naH1}</h1><p>${t.naP}</p><a class="more-btn" href="${rc.u('news')}" style="margin-top:10px">${t.naRecap} <i aria-hidden="true">→</i></a></div>${C.sponsorBox(rc, 'actus')}${adResponsive(rc, 'haut', 'ad-top')}${content}${listEnd(rc, 'actus-liste-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: pg > 1 ? `${t.naTitle} · ${t.naPage(pg, pages)}` : t.naTitle, description: t.naDesc, path: rc.u('newsall', pg), alternates: alts(rc, 'newsall'), body, active: 'actus', noindex: true };
}

/** Fiche d'un match : infos lues par l'IA (avec source) puis jusqu'à 3 titres qui parlent d'une des deux équipes. */
function matchNews(rc, items, m) {
  const ids = [m.domicile.teamId, m.exterieur.teamId].filter((x) => x != null).map(String);
  const list = pickNews(rc, items, 3, ids);
  const facts = (m.prono && m.prono.actu && m.prono.actu.faits) || [];
  if (!list.length && !facts.length) return '';
  const factsHtml = facts.length ? `<ul class="fk">${facts.map((f) => `<li>${esc(rc.t.fact(f))}<a href="${esc(f.lien)}" target="_blank" rel="nofollow noopener noreferrer">${esc(f.source)}</a></li>`).join('')}</ul><p class="note" style="margin:6px 0 10px">${rc.t.newsFactsNote}</p>` : '';
  return `<div class="box"><div class="lbl">${facts.length ? rc.t.newsFacts : rc.t.newsTeams}</div>${factsHtml}${list.length ? `<div class="nwl">${list.map((x) => newsLink(rc, x)).join('')}</div><p class="note" style="margin-top:8px">${rc.t.newsNote}</p>${newsAllBtn(rc)}` : ''}</div>`;
}

/** Onglets « Pronostics | Coupons » en tête des deux pages de bilan. */
const bilanTabs = (rc, active) => `<nav class="bt" aria-label="${esc(rc.t.bcLinkTitle)}"><a href="${rc.u('bilan')}"${active === 'p' ? ' aria-current="page"' : ''}>${rc.t.bcTabP}</a><a href="${rc.u('bilancoupons')}"${active === 'c' ? ' aria-current="page"' : ''}>${rc.t.bcTabC}</a></nav>`;

/** Encadré de la page Bilan qui renvoie vers le bilan des coupons, avec le chiffre clé. */
function couponsBilanLink(rc, coupons) {
  const t = rc.t;
  const s = summarizeCoupons(coupons || []);
  return `<div class="box cbl"><div class="lbl">${t.bcLinkTitle}</div><p>${s.n ? esc(t.bcLinkP(s.n, s.taux)) : t.bcLinkPNone}</p><a class="more-btn" href="${rc.u('bilancoupons')}">${t.bcLinkBtn} <i aria-hidden="true">→</i></a></div>`;
}

/** Page « Bilan des coupons » : tous les coupons archivés (gagnés, perdus, en cours), par jour, avec cote équivalente estimée. 10 jours par page. */
const BC_DAYS_PER_PAGE = 10;
function couponsBilan(rc, { coupons, page, learn }) {
  const t = rc.t;
  const list = coupons || [];
  const s = summarizeCoupons(list);
  const settled = list.filter((c) => c.statut === 'gagne' || c.statut === 'perdu');
  const odds = (c) => coupon.fairOdds(c.prob) || 0;
  const avg = (arr) => (arr.length ? arr.reduce((a, c) => a + odds(c), 0) / arr.length : 0);
  const won = settled.filter((c) => c.statut === 'gagne');
  const best = won.slice().sort((a, b) => odds(b) - odds(a))[0];
  // série en cours : coupons réglés les plus récents de même issue
  const recent = settled.slice().sort((a, b) => (a.jour === b.jour ? a.n - b.n : a.jour < b.jour ? 1 : -1));
  let streak = 0;
  for (const c of recent) { if (c.statut === recent[0].statut) streak++; else break; }
  const o = (x) => (x ? coupon.formatOdds(x, rc.lang) : '–');
  const kpi = (big, label) => `<div class="kpi"><b class="num">${big}</b><span>${label}</span></div>`;
  const kpis = `<div class="kpis">${kpi(s.n, t.bcSettled)}${kpi(s.gagnes, t.bcWon)}${kpi(s.perdus, t.bcLost)}${kpi(s.taux == null ? '–' : `${s.taux} %`, t.bcRate)}</div>`;
  const last10 = `<div class="l10" aria-label="${esc(t.bcLast10)}">${recent.slice(0, 10).map((c) => `<span class="${c.statut}" title="${esc(`${t[LEVEL_KEY[c.nom]] || c.nom} · ${dateCourte(c.jour + 'T12:00:00Z', rc.lang)}`)}">${c.statut === 'gagne' ? '✅' : '❌'}</span>`).join('')}</div>`;
  const tiers = ['prudent', 'equilibre', 'audacieux'].filter((k) => s.parNiveau[k] && s.parNiveau[k].n).map((k) => {
    const v = s.parNiveau[k];
    const arr = settled.filter((c) => c.nom === k);
    return `<div class="ctr"><div class="row"><span>${esc(t[LEVEL_KEY[k]])}</span><div class="tk"><i style="width:${v.taux}%"></i></div><span class="num">${v.taux} %</span></div><small>${esc(t.bcTierRow(v.gagnes, v.n, v.taux, v.annonce, o(avg(arr))))}</small></div>`;
  }).join('');
  const summary = s.n
    ? `<div class="box"><div class="lbl">${t.bcSettled}</div>${kpis}<div class="note" style="margin:6px 0 10px">${[
      s.annonce != null ? `${s.annonce} % ${t.bcAnnounced}` : '', `${t.bcOddsAvg} ≈ ${o(avg(settled))}`, won.length ? `${t.bcOddsWon} ≈ ${o(avg(won))}` : '',
      best ? `${t.bcBest} ≈ ${o(odds(best))} (${dateCourte(best.jour + 'T12:00:00Z', rc.lang)})` : '',
    ].filter(Boolean).map(esc).join(' · ')}</div>` +
      `${streak >= 2 ? `<p class="stk2">${esc((recent[0].statut === 'gagne' ? t.bcStreakWon : t.bcStreakLost)(streak))}</p>` : ''}${last10}` +
      `<div class="lbl" style="margin-top:12px">${t.bcTiers}</div><div class="hb">${tiers}</div><p class="note" style="margin-top:10px">${t.bcOddsNote}</p></div>`
    : `<div class="box"><p>${t.bcEmpty}</p></div>`;
  // liste : par jour, du plus récent au plus ancien, 10 jours par page
  const days = [...new Set(list.map((c) => c.jour))].sort().reverse();
  const pages = Math.max(1, Math.ceil(days.length / BC_DAYS_PER_PAGE));
  const pg = Math.min(Math.max(1, page || 1), pages);
  const shown = days.slice((pg - 1) * BC_DAYS_PER_PAGE, pg * BC_DAYS_PER_PAGE);
  const blocks = shown.map((d, i) => `<section class="bcd"><h3>${esc(t.bcDay(dateCourte(d + 'T12:00:00Z', rc.lang)))}</h3><div class="acs">${list.filter((c) => c.jour === d).sort((a, b) => a.n - b.n).map((c) => archivedCoupon(rc, c)).join('')}</div></section>${i === 1 ? adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) : ''}`).join('');
  const pager = pages > 1
    ? `<nav class="pgr" aria-label="${esc(t.naPage(pg, pages))}">${pg > 1 ? `<a class="btn sec" href="${rc.u('bilancoupons', pg - 1)}" rel="prev">${t.naPrev}</a>` : '<span></span>'}<span class="note">${t.naPage(pg, pages)}</span>${pg < pages ? `<a class="btn sec" href="${rc.u('bilancoupons', pg + 1)}" rel="next">${t.naNext}</a>` : '<span></span>'}</nav>`
    : '';
  const filters = list.length ? `<div class="cfl" role="group" aria-label="${esc(t.bcSettled)}"><button type="button" aria-pressed="true" data-f="">${t.bcAll}</button><button type="button" aria-pressed="false" data-f="gagne">${t.bcFWon}</button><button type="button" aria-pressed="false" data-f="perdu">${t.bcFLost}</button><button type="button" aria-pressed="false" data-f="ouvert">${t.bcFOpen}</button></div>` : '';
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero">${bilanTabs(rc, 'c')}<h1>${t.bcH1}</h1><p>${t.bcP}</p></div>${adResponsive(rc, 'haut', 'ad-top')}${summary}${couponLearningBox(rc, learn)}${filters}<div id="bcl">${blocks}</div>${pager}` +
    `<div class="sh"><a class="btn sec" href="${rc.u('bilan')}">${t.bcBack}</a><a class="btn" href="${rc.u('coupon')}">${t.bcBuild}</a></div>${listEnd(rc, 'bilan-coupons-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: pg > 1 ? `${t.bcTitle.split(' · ')[0]} · ${t.naPage(pg, pages)}` : t.bcTitle.split(' · ')[0], description: t.bcDesc, path: rc.u('bilancoupons', pg), alternates: alts(rc, 'bilancoupons'), body, active: 'bilan' };
}

/** Bilan : réussite selon les signaux affichés (seulement quand il y a assez de pronostics concernés). */
function signalBox(rc, parSignal) {
  const sg = parSignal || {};
  const rows = ['aucun', 'actu', 'limite'].filter((k) => sg[k] && sg[k].n >= 1);
  if (!rows.length || !((sg.actu && sg.actu.n >= 10) || (sg.limite && sg.limite.n >= 10))) return '';
  const t = rc.t;
  return `<div class="box"><div class="lbl">${t.sigTitle}</div><p class="note" style="margin:8px 0">${t.sigP}</p><div class="hb">${rows.map((k) => `<div class="row"><span>${esc(t.sigLabel[k])}</span><div class="tk"><i style="width:${sg[k].taux == null ? 0 : sg[k].taux}%"></i></div><span class="num">${sg[k].taux == null ? '–' : pct(rc, sg[k].taux)} · ${sg[k].n}</span></div>`).join('')}</div></div>`;
}

function flashCoupons(rc, pool) {
  if (!pool || pool.length < 2) return '';
  const sugg = suggestions(rc, pool, true);
  if (!sugg) return '';
  const t = rc.t;
  return `${C.sponsorBox(rc, 'coupon')}<div class="lbl" style="margin-top:6px">${t.flashCoupons}</div><div class="box"><p class="note" style="margin:0 0 8px">${t.flashCouponsP}</p><div class="sg">${sugg}</div><a class="more-btn" href="${rc.u('coupon')}">${t.flashCouponsBtn} <i aria-hidden="true">→</i></a></div>`;
}

function home(rc, { matches, bilan, pool: couponPool, coupons, news, recap }) {
  const t = rc.t;
  const pool = matches.filter((m) => (m.prono && m.prono.visible !== false) || m.statut !== 'prevu');
  // les actus sont réparties sans doublon : 2 sous les coupons flash, une après chaque pub de la liste des matchs, le reste en grand format en bas
  const allNews = pickNews(rc, news, 30);
  const newsTop = allNews.slice(0, recap ? 1 : 2);
  const topN = newsTop.length;
  const newsInList = allNews.slice(topN, topN + 6);
  const body = `<div class="wrap">${C.sportTabs(rc)}${C.dayRail(rc, null)}${C.leagueRail(rc, null)}` +
    `<div class="layout"><div class="col"><div class="hero"><h1>${t.heroH1}</h1><p>${t.heroP} <a href="${rc.u('legal', 'a-propos')}" class="hmore">${t.heroMore} →</a></p></div>` +
    // ordre : bilan (s'il est bon), pub du haut (dans le premier écran du téléphone), coupons gagnants, canal WhatsApp, flash du jour, coupons flash,
    // puis les actus verticales (avec une pub au milieu), puis les matchs
    `${bilanHero(rc, bilan)}${adResponsive(rc, 'haut', 'ad-top')}${exploitsBox(rc, coupons)}${C.sponsorBox(rc, 'accueil')}${channelBanner(rc, 'accueil')}${flashBlock(rc, pool)}${flashCoupons(rc, couponPool)}${newsList(rc, newsTop, recap)}<h2 class="lbl" style="margin-top:6px">${t.theMatches}</h2>${pool.length ? groupedCards(rc, pool, null, () => newsOne(rc, newsInList.shift())) + newsBig(rc, newsInList.splice(0).concat(allNews.slice(topN + 6, topN + 14))) + listEnd(rc, 'accueil-fin') : emptyDay(rc)}${C.advBox(rc)}` +
    `</div>${sideColumn(rc, { bilan })}</div></div>`;
  return {
    title: t.homeTitle, description: t.homeDesc, path: rc.u('home'), alternates: alts(rc, 'home'), body, active: 'football',
    ld: { '@context': 'https://schema.org', '@type': 'WebSite', name: rc.site.nom, url: C.url(rc, rc.u('home')), inLanguage: rc.lang },
  };
}

/** Page d'un jour (/football/aujourdhui, /en/football/today, /football/2026-10-18…). */
function day(rc, { jour, matches, bilan }) {
  const t = rc.t;
  const label = jour === rc.today ? t.dayLabelToday : jour === rc.tomorrow ? t.dayLabelTomorrow : t.dayLabelOther;
  const slug = rc.dayAliases[jour] || jour;
  const date = dateLongue(jour + 'T12:00:00Z', rc.lang);
  const body = `<div class="wrap">${C.sportTabs(rc)}${C.dayRail(rc, jour)}${C.leagueRail(rc, null)}<div class="layout"><div class="col"><div class="hero"><h1>${t.dayH1(esc(label))}</h1><p>${esc(t.dayP(date, matches.length))}</p></div>` +
    `${adResponsive(rc, 'haut', 'ad-top')}${matches.length ? listWithAds(rc, matches.map((m) => matchCard(rc, m))) + listEnd(rc, 'jour-fin') : emptyDay(rc)}</div>${sideColumn(rc, { bilan })}</div></div>`;
  return { title: t.dayTitle(label, date), description: t.dayDesc(date, matches.length), path: rc.u('day', slug), alternates: alts(rc, 'day', slug), body, active: 'football' };
}

/** Page d'un championnat. */
function league(rc, { league: lg, matches, results, bilanLigue }) {
  const t = rc.t;
  const nom = C.leagueLabel(rc, lg);
  const body = `<div class="wrap">${C.sportTabs(rc)}${C.leagueRail(rc, lg.slug)}<div class="layout"><div class="col"><div class="hero"><h1>${t.leagueH1(esc(nom))}</h1><p>${esc(t.leagueP(lg.pays || ''))}</p></div>` +
    `${adResponsive(rc, 'haut', 'ad-top')}${bilanLigue && bilanLigue.taux != null ? `<div class="box bil"><div class="big num">${pct(rc, bilanLigue.taux)}</div><div><p>${esc(t.leagueBilan(nom, bilanLigue.n))}</p></div></div>` : ''}` +
    `<h2 class="lbl">${t.upcoming}</h2>${matches.length ? groupedCards(rc, matches) : emptyDay(rc)}` +
    `${results.length ? `<h2 class="lbl" style="margin-top:8px">${t.lastResults}</h2>${results.map((m) => matchCard(rc, m)).join('')}` : ''}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: t.leagueTitle(nom), description: t.leagueDesc(nom), path: rc.u('league', lg.slug), alternates: alts(rc, 'league', lg.slug), body, active: 'football' };
}

function probRows(rc, p) {
  const t = rc.t;
  const row = (l, v, c) => `<div class="row"><span>${l}</span><div class="tk"><i style="width:${v}%;background:${c}"></i></div><b class="num">${pct(rc, v)}</b></div>`;
  return row(t.pHome, p.probas['1'], 'var(--flash)') + row(t.pDraw, p.probas.N, '#6b7899') + row(t.pAway, p.probas['2'], 'var(--cy)') + row(t.pOver, p.plus25, 'var(--cy)') + row(t.pBtts, p.bttsOui, 'var(--cy)');
}

/** Texte rédigé dans la langue de la page (null si l'analyse anglaise n'existe pas encore). */
const textOf = (rc, p) => (p ? (rc.lang === 'en' ? p.texteEn || null : p.texte) : null);
const textSource = (rc, p) => (rc.lang === 'en' ? p.sourceTexteEn : p.sourceTexte);

/** Balisage SportsEvent (schema.org). */
function sportsEvent(rc, m) {
  const ev = {
    '@context': 'https://schema.org', '@type': 'SportsEvent', inLanguage: rc.lang,
    name: `${m.domicile.nom} – ${m.exterieur.nom}`, startDate: m.coupDEnvoi,
    eventStatus: m.statut === 'reporte' ? 'https://schema.org/EventPostponed' : 'https://schema.org/EventScheduled',
    sport: 'Football', url: C.url(rc, rc.u('match', m)),
    homeTeam: { '@type': 'SportsTeam', name: m.domicile.nom }, awayTeam: { '@type': 'SportsTeam', name: m.exterieur.nom },
    competitor: [{ '@type': 'SportsTeam', name: m.domicile.nom }, { '@type': 'SportsTeam', name: m.exterieur.nom }],
    organizer: { '@type': 'SportsOrganization', name: leagueName(rc, m) },
    location: { '@type': 'Place', name: (m.lieu && m.lieu.nom) || m.domicile.nom, address: (m.lieu && m.lieu.ville) || m.pays || '' },
  };
  const tx = textOf(rc, m.prono);
  if (tx) ev.description = tx.resume;
  return ev;
}

/** Données du match pour le navigateur (coupons) : marchés, libellés dans la langue de la page, matrice de scores. */
function matchJson(rc, m) {
  const p = m.prono;
  return {
    id: m.id, nom: titleOf(m), ligue: leagueName(rc, m), t: m.coupDEnvoi, u: rc.u('analysis', m),
    marches: p.marches.map((x) => ({ k: x.cle, l: betLabel(rc, m, x), f: famLabel(rc, x.famille), p: x.pct, r: x.fiabilite[0] })), matrice: unpackMatrix(p.matrice),
  };
}
const jsonScript = (id, obj) => `<script type="application/json" id="${id}">${JSON.stringify(obj).replace(/</g, '\\u003c')}</script>`;

const addBtn = (rc, m, mk) => `<button type="button" class="add" data-add="${esc(m.id)}|${esc(mk.cle)}" aria-pressed="false" aria-label="${esc(rc.t.addAria(betLabel(rc, m, mk)))}">＋</button>`;

/**
 * Plus de pronostics sur un match : les meilleurs paris de chaque famille (jusqu'à n), hors pronostic principal,
 * fiabilité moyenne ou haute et probabilité utile (ni douteuse, ni évidente). Classés par groupe d'affichage.
 */
const GROUPS = [['gMain', ['Résultat', 'Buts']], ['gHalf', ['Mi-temps', 'Handicap', 'Score']], ['gOther', ['Corners', 'Tirs', 'Cartons & fautes', 'Joueurs', 'Spéciaux']]];
function moreMarkets(p, n = 3) {
  const main = p.principal && p.principal.cle;
  const byFam = {};
  for (const x of p.marches || []) {
    if (x.cle === main || x.fiabilite === 'faible' || x.pct < 55 || x.pct >= coupon.MAX_USEFUL_PCT) continue;
    (byFam[x.famille] = byFam[x.famille] || []).push(x);
  }
  return GROUPS.map(([key, fams]) => ({ key, items: fams.filter((f) => byFam[f]).flatMap((f) => byFam[f].sort((a, b) => b.pct - a.pct).slice(0, n)) })).filter((g) => g.items.length);
}

/** Marchés solides à proposer d'un clic. */
function solidMarkets(p, n = 3) {
  const fam = new Set();
  const out = [];
  for (const m of p.marches.filter((x) => x.fiabilite !== 'faible' && x.pct >= 65 && x.pct < coupon.MAX_USEFUL_PCT).sort((a, b) => b.pct - a.pct)) {
    if (fam.has(m.famille)) continue;
    fam.add(m.famille); out.push(m);
    if (out.length === n) break;
  }
  return out;
}

function h2hTable(rc, h2h) {
  const t = rc.t;
  return `<div class="tw"><table class="t"><thead><tr><th>${t.date}</th><th>${t.fixture}</th><th>${t.score}</th></tr></thead><tbody>${h2h.map((x) => `<tr><td>${esc(x.date)}</td><td>${esc(x.dom)} – ${esc(x.ext)}</td><td class="num">${x.sd}-${x.se}</td></tr>`).join('')}</tbody></table></div>`;
}

/** Fiche match : verdict visible tout de suite, résumé du pronostic. */
function match(rc, { m, same, h2h, news }) {
  const t = rc.t;
  const p = m.prono;
  const path = rc.u('match', m);
  const done = m.statut === 'termine' && m.resultat;
  const titre = titleOf(m);
  const lgName = leagueName(rc, m);
  const verdict = p && p.visible !== false
    ? `<div class="big"><small>${t.ourPrediction}</small><b>${esc(pickLabel(rc, m))}</b></div><div><div class="gauge" role="img" aria-label="${esc(t.confLevel)} ${pct(rc, p.principal.confiance)}"><i style="width:${p.principal.confiance}%"></i></div><div class="gl"><span>${t.confLevel}${p.principal.basseConfiance ? t.lowConf : ''}</span><b class="num">${pct(rc, p.principal.confiance)}</b></div></div>`
    : `<div class="big"><small>${t.prediction}</small><b>${t.inPrep}</b></div>`;
  const result = done ? `<div class="score num">${m.resultat.scoreDom} - ${m.resultat.scoreExt} ${m.resultat.reussi === true ? `<span class="badge-ok">${t.success}</span>` : m.resultat.reussi === false ? `<span class="badge-ko">${t.failed}</span>` : ''}</div>` : '';
  const tx = textOf(rc, p);
  const analyse = tx ? `<div class="box an"><div class="lbl">${t.analysis}</div><span class="ai">${textSource(rc, p) === 'secours' ? t.aiFallback : t.aiBadge}</span><p>${esc(tx.analyse)}</p><ul class="kp">${tx.pointsCles.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></div>` : '';
  const h2hHtml = h2h && h2h.length ? `<div class="box"><div class="lbl">${t.h2h}</div>${h2hTable(rc, h2h)}</div>` : '';
  const solid = p ? solidMarkets(p) : [];
  const moreGroups = p && p.visible !== false ? moreMarkets(p) : [];
  const opt = (x) => `<div class="op ${lvlClass(x.pct)}"><span>${esc(betLabel(rc, m, x))}<small>${esc(famLabel(rc, x.famille))}</small></span><b class="num">${pct(rc, x.pct)}</b>${addBtn(rc, m, x)}</div>`;
  // les groupes sont séparés par des annonces : native après le premier, bannière après le deuxième
  const between = [adSlot(rc, 'native', { cls: 'ad-nat' }), adResponsive(rc, 'fin', 'ad-end')];
  const morePronos = moreGroups.length ? `<div class="box moreb"><div class="lbl">${t.morePronos}</div><p class="note" style="margin:6px 0 4px">${t.morePronosP}</p>` +
    moreGroups.map((g, i) => `<h3 class="gh">${t[g.key]}</h3><div class="opts">${g.items.map(opt).join('')}</div>${i < moreGroups.length - 1 ? between[i] || '' : ''}`).join('') +
    `<a class="more-btn" href="${rc.u('analysis', m)}">${t.moreAnalysisBtn} <i aria-hidden="true">→</i></a></div>` : '';
  const addBox = morePronos;
  const others = same.filter((x) => x.id !== m.id).slice(0, 4);
  const side = sideColumn(rc, {
    afl: 'fiche',
    extra: others.length ? `<div class="box"><div class="lbl">${t.otherMatches}</div><div class="oml">${others.map((x) => `<a class="om" href="${rc.u('match', x)}"><b>${esc(titleOf(x))}</b><span class="pk">${esc(x.prono ? pickLabel(rc, x) : t.inPrep)}</span><span class="more sm">${t.moreDetails} <i aria-hidden="true">›</i></span></a>`).join('')}</div></div>` : '',
  });
  const wa = `https://wa.me/?text=${encodeURIComponent(`${t.waMatch(titre, p ? `${pickLabel(rc, m)} (${pct(rc, p.principal.confiance)})` : t.prediction)} ${C.url(rc, path)}`)}`;
  const body = `<div class="wrap"><nav class="crumb" aria-label="${esc(t.crumb)}"><a href="${rc.u('day', 'aujourdhui')}">Football</a> › <a href="${rc.u('league', m.leagueSlug)}">${esc(lgName)}</a> › ${esc(titre)}</nav>` +
    `<div class="layout"><div class="col"><div class="vd"><h1>${crest(m.domicile, true)}<span>${esc(m.domicile.nom)}</span><span class="vs">${t.vs}</span><span>${esc(m.exterieur.nom)}</span>${crest(m.exterieur, true)}</h1>` +
    `<div class="meta">${esc(lgName)}${m.journee ? ` · ${esc(t.matchday(m.journee))}` : ''} · ${esc(dateLongue(m.coupDEnvoi, rc.lang))} · ${timeEl(rc, m.coupDEnvoi)}</div>${result}${verdict}${p && p.fragile ? `<p class="note frag">⚠ ${t.fragileNote}</p>` : ''}</div>` +
    `<div class="follow" data-follow="${esc(m.domicile.teamId)}|${esc(m.exterieur.teamId)}" data-names="${esc(m.domicile.nomCourt)}|${esc(m.exterieur.nomCourt)}" hidden><small>${t.followLbl}</small></div>` +
    `${adResponsive(rc, 'verdict', 'ad-verdict')}` +
    (p ? `<a class="det" href="${rc.u('analysis', m)}"><div><b>${t.seeAnalysis}</b><span>${esc(t.seeAnalysisSub(p.marches.length))}</span></div><i>→</i></a>` : '') +
    (p && p.visible !== false ? `<div class="box"><div class="lbl">${t.probsTitle}</div><div class="pb">${probRows(rc, p)}</div><p class="note" style="margin-top:12px">${t.likelyScore}${colon(rc)} <b style="color:var(--tx)">${esc(p.scoreProbable)}</b></p></div>` : '') +
    `${analyse}${adSlot(rc, 'fiche_native', { cls: 'ad-nat' })}${h2hHtml}${tagSlot(rc, 'video', 'video')}${aflCard(rc, 'fiche', 0)}${addBox}${tagSlot(rc, 'affiche', 'poster')}${matchNews(rc, news, m)}${partnerCard(rc, 'fiche')}` +
    `<div class="sh"><a class="wa" href="${wa}" target="_blank" rel="noopener">${t.shareWa}</a><button type="button" data-copy="${esc(C.url(rc, path))}">${t.copyLink}</button></div>` +
    `<p class="note">${t.matchDisclaimer}</p></div>${side}</div></div>` +
    (p ? jsonScript('pf-match', matchJson(rc, m)) : '');
  return {
    title: t.matchTitle(titre, lgName, dateCourte(m.coupDEnvoi, rc.lang)),
    description: tx ? t.matchDescIa(tx.resume, titre) : t.matchDesc(titre, lgName, dateLongue(m.coupDEnvoi, rc.lang)),
    path, alternates: alts(rc, 'match', m), body, ld: sportsEvent(rc, m), active: 'football',
  };
}

function cmpRow(rc, r) {
  const max = Math.max(r.dom, r.ext, 0.01) * 1.15;
  const w = (v) => Math.round((v / max) * 100);
  const f = (v) => (Number.isInteger(v) ? String(v) : fr(v, 1, rc.lang));
  return `<div class="cmp"><span class="n">${esc(rc.t.cmp[r.cle] || r.label)}</span><b class="num">${f(r.dom)}</b><div class="dual"><span><i style="width:${w(r.dom)}%;background:var(--flash)"></i></span><span><i style="width:${w(r.ext)}%;background:var(--cy)"></i></span></div><b class="num">${f(r.ext)}</b></div>`;
}

function formList(rc, recent) {
  const t = rc.t;
  const rows = recent.slice().sort((a, b) => (a.date < b.date ? 1 : -1)).slice(0, 5);
  if (!rows.length) return `<p class="note">${t.noHistory}</p>`;
  const map = rc.lang === 'en' ? { V: 'W', N: 'D', D: 'L' } : { V: 'V', N: 'N', D: 'D' };
  return `<div class="fl">${rows.map((e) => { const r = e.gf > e.ga ? 'V' : e.gf === e.ga ? 'N' : 'D'; return `<div><i class="${r}">${map[r]}</i><span>${e.venue === 'home' ? t.homeShort : t.awayShort} vs ${esc(e.opp)}${colon(rc)} ${e.gf}-${e.ga}</span><em>${esc(e.date.slice(0, 10))}</em></div>`; }).join('')}</div>`;
}

/** Coupons proposés (Prudent 2, Équilibré 3, Audacieux 5) à partir d'un ensemble de matchs. */
function suggestions(rc, pool, withNames) {
  const t = rc.t;
  const poolMap = {};
  const byId = {};
  for (const x of pool) { if (isFragile(x)) continue; byId[x.id] = x; poolMap[x.id] = x.prono.marches.map((mk) => ({ key: mk.cle, libelle: mk.libelle, famille: mk.famille, pct: mk.pct, fiabilite: mk.fiabilite })); }
  return [[2, t.prudent], [3, t.balanced], [5, t.bold]].map(([n, nom]) => {
    const sel = coupon.suggest(poolMap, n);
    if (sel.length < 2) return '';
    const pr = coupon.couponProbability(sel.map((s) => ({ matchId: s.matchId, key: s.key, pct: s.pct })), null).prob;
    const lab = (s) => { const m = byId[s.matchId]; const l = betLabel(rc, m, { cle: s.key, libelle: s.libelle }); return withNames ? `${titleOf(m)}${colon(rc)} ${l}` : l; };
    const hash = esc(sel.map((s) => s.matchId + '|' + s.key).join(','));
    const ids = [...new Set(sel.map((x) => x.matchId))];
    const details = ids.map((id) => `<a href="${rc.u('analysis', byId[id])}">${esc(titleOf(byId[id]))} <i aria-hidden="true">›</i></a>`).join('');
    return `<div class="sgi"><a href="${rc.u('coupon')}#${hash}" data-sug="${hash}"><b>${nom} · ${sel.length} ${t.selections}</b><span>${esc(sel.map(lab).join(' · '))}</span><em class="num">${pct(rc, Math.round(pr * 100))}<small>${esc(t.sgOdds(oddsOf(rc, pr)))}</small></em></a><div class="sgd"><small>${t.moreDetails}${colon(rc)}</small>${details}</div></div>`;
  }).join('');
}

/* ---------- « Le point foot » : articles quotidiens rédigés par l'IA, sources citées ---------- */
const artOf = (a, lang) => (lang === 'en' && a.en ? a.en : a.fr);
const coverStyle = (a) => `background:linear-gradient(135deg,${esc((a.couleurs && a.couleurs[0]) || '#1b3a8a')},${esc((a.couleurs && a.couleurs[1]) || '#0a1f4d')})`;
const artDate = (rc, a) => dateLongue(`${a.jour}T12:00:00Z`, rc.lang);
const pickOf = (rc, r) => (rc.lang === 'en' && r.cle ? labels.principalLabel(r.cle, r.dom, r.ext, 'en') || r.pick : r.pick);

/** Carte d'un article (accueil et liste) : couverture générée à nos couleurs, titre, chapô. */
function recapCard(rc, a) {
  const x = artOf(a, rc.lang);
  return `<a class="rcp" href="${rc.u('article', a)}"><span class="rcpc" style="${coverStyle(a)}"><i aria-hidden="true">⚡</i><small>${rc.t.pfCoverKicker}</small></span><span class="rcpt"><small>${esc(artDate(rc, a))}</small><b>${esc(x.titre)}</b><span>${esc(x.chapo)}</span></span></a>`;
}

/** Liste des articles (/actus). */
function newsIndex(rc, { articles }) {
  const t = rc.t;
  const list = articles.length
    ? articles.map((a, i) => recapCard(rc, a) + ((articles.length <= 2 ? i === 0 : i % 2 === 1 && i < articles.length - 1) ? adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) : '') + (i === 4 && articles.length > 6 ? tagSlot(rc, 'carrousel', 'carousel') : '')).join('')
    : `<div class="box"><p>${t.pfEmpty}</p></div>`;
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero"><h1>${t.pfIndexH1}</h1><p>${t.pfIndexP}</p>${newsAllBtn(rc)}</div>${adResponsive(rc, 'haut', 'ad-top')}<div class="rcl">${list}</div>${listEnd(rc, 'actus-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: t.pfIndexTitle, description: t.pfIndexDesc, path: rc.u('news'), alternates: alts(rc, 'news'), body, active: 'actus' };
}

/** Page « Mes notifications » : la liste est remplie dans le navigateur (elle dépend de son abonnement), la page elle-même est la même pour tous. */
function notifPage(rc) {
  const t = rc.t;
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero"><h1>${t.ibxH1}</h1><p>${t.ibxP}</p></div><div id="pf-inbox" class="ibx" data-path="${esc(rc.u('notifs'))}"><p class="note">${t.ibxLoading}</p></div>${C.shareBox(rc, 'notifs')}${C.mailBox(rc, 'notifs')}${adResponsive(rc, 'haut', 'ad-top')}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: t.ibxTitle, description: t.ibxP, path: rc.u('notifs'), body, active: '', noindex: true };
}

/** Page d'un article « Le point foot ». */
function article(rc, { a }) {
  const t = rc.t;
  const x = artOf(a, rc.lang);
  const date = artDate(rc, a);
  const path = rc.u('article', a);
  const sections = x.sections.map((s, i) => `<h2>${esc(s.titre)}</h2>${String(s.texte).split(/\n+/).filter(Boolean).map((para) => `<p>${esc(para)}</p>`).join('')}${i % 2 === 0 && i < x.sections.length - 1 ? adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) : ''}`).join('');
  const retain = `<div class="box"><div class="lbl">${t.pfRetain}</div><ul class="ck">${x.retenir.map((r) => `<li>${esc(r)}</li>`).join('')}</ul></div>`;
  const res = (a.resultats || []).length
    ? `<div class="box"><div class="lbl">${t.pfResults}</div><div class="rl">${a.resultats.map((r) => `<a href="${rc.u('match', r)}"><span>${r.reussi === true ? '✅' : r.reussi === false ? '❌' : '•'}</span><span>${esc(r.dom)} ${r.scoreDom}-${r.scoreExt} ${esc(r.ext)}${r.pick && r.reussi != null ? `<br><em>${t.ourPick}${colon(rc)} ${esc(pickOf(rc, r))}</em>` : ''}</span><i class="chev" aria-hidden="true">›</i></a>`).join('')}</div></div>`
    : '';
  const watch = (a.matchs || []).length
    ? `<div class="box"><div class="lbl">${t.pfWatch}</div><p class="note" style="margin:8px 0">${t.pfWatchP}</p><div class="oml">${a.matchs.map((m) => `<a class="om" href="${rc.u('match', m)}"><b>${esc(m.titre)}</b><span class="pk">${esc(pickOf(rc, m))} · ${pct(rc, m.conf)}${m.fragile ? ` · ⚠ ${t.fragileLbl}` : ''}</span><span class="more sm">${t.pfDetails} <i aria-hidden="true">›</i></span></a>`).join('')}</div></div>`
    : '';
  const src = (a.sources || []).length
    ? `<div class="box"><div class="lbl">${t.pfSources}</div><p class="note" style="margin:8px 0">${t.pfSourcesP}</p><ul class="srcl">${a.sources.map((s) => `<li><b>${esc(s.nom)}</b> · <a href="${esc(s.lien)}" target="_blank" rel="nofollow noopener noreferrer">${esc(s.titre)}</a></li>`).join('')}</ul></div>`
    : '';
  const wa = `https://wa.me/?text=${encodeURIComponent(`${x.titre} ${C.url(rc, path)}`)}`;
  const body = `<div class="wrap"><nav class="crumb" aria-label="${esc(t.crumb)}"><a href="${rc.u('home')}">${esc(rc.site.nom)}</a> › <a href="${rc.u('news')}">${t.pfTitle}</a> › ${esc(date)}</nav>` +
    `<div class="layout"><div class="col"><article class="art"><div class="cover" style="${coverStyle(a)}"><i aria-hidden="true">⚡</i><small>${t.pfCoverKicker}</small><b>${esc(date)}</b></div>` +
    `<h1>${esc(x.titre)}</h1><p class="meta">${esc(date)} · ${t.pfBy}</p><p class="chapo">${esc(x.chapo)}</p>${adResponsive(rc, 'haut', 'ad-top')}` +
    `${sections}${mobRect(rc)}${retain}${res}${adSlot(rc, 'native', { cls: 'ad-nat', variant: '' })}${watch}${aflCard(rc, 'article', 0)}${src}` +
    `<div class="sh"><a class="wa" href="${wa}" target="_blank" rel="noopener">${t.pfShare}</a><button type="button" data-copy="${esc(C.url(rc, path))}">${t.copyLink}</button></div><p class="note">${t.pfDisclaimer}</p></article>${listEnd(rc, 'article-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  const ld = {
    '@context': 'https://schema.org', '@type': 'NewsArticle', headline: x.titre.slice(0, 110), description: x.chapo, inLanguage: rc.lang,
    datePublished: a.creeLe, dateModified: a.creeLe, mainEntityOfPage: C.url(rc, path),
    author: { '@type': 'Organization', name: rc.site.nom }, publisher: { '@type': 'Organization', name: rc.site.nom },
    citation: (a.sources || []).map((s) => s.lien),
  };
  return { title: `${x.titre} · ${rc.site.nom}`, description: t.pfDesc(date), path, alternates: alts(rc, 'article', a), body, ld, active: 'actus' };
}

/** Page de détail d'une actu : titre et extrait cités avec leur source, lien vers l'article d'origine, puis NOTRE éclairage (matchs, pronostics, notes d'équipes). */
function story(rc, { n, matches, related, recap, flash }) {
  const t = rc.t;
  const path = storyPath(rc, n);
  const date = dateLongue(n.date, rc.lang);
  const first = (matches || [])[0];
  const colors = first && first.domicile.couleurs && first.domicile.couleurs.length >= 2 ? first.domicile.couleurs : ['#1b3a8a', '#0a1f4d'];
  const cover = `<div class="cover" style="background:linear-gradient(135deg,${esc(colors[0])},${esc(colors[1])})"><i aria-hidden="true">⚡</i><small>${t.stKicker}</small><b>${esc(n.source)} · ${esc(timeAgo(rc, n.date))}</b></div>`;
  // média : vidéo YouTube (lecteur chargé au clic, mode sans cookie), sinon image d'aperçu du site d'origine (créditée, avec lien), sinon bandeau coloré
  const credit = `<figcaption>${esc(t.stCredit(n.source))} · <a href="${esc(n.lien)}" target="_blank" rel="nofollow noopener noreferrer">${esc(n.source)} ↗</a></figcaption>`;
  const vid = /^[A-Za-z0-9_-]{11}$/.test(n.videoId || '') ? n.videoId : null;
  const media = vid
    ? `<figure class="stm"><button type="button" class="stvid" data-v="${vid}" aria-label="${esc(t.stPlay)}" style="background-image:url(https://i.ytimg.com/vi/${vid}/hqdefault.jpg)"><i aria-hidden="true">▶</i><span>${t.stPlay}</span></button>${credit}</figure>`
    : n.image
      ? `<figure class="stm"><a class="stimg${n.video ? ' vid' : ''}" href="${esc(n.lien)}" target="_blank" rel="nofollow noopener noreferrer"><img src="${esc(n.image)}" alt="${esc(n.titre)}" width="1200" height="630" referrerpolicy="no-referrer" decoding="async"></a>${credit}</figure>`
      : cover;
  const a = buzz.assess(n, new Date(n.date));
  const topics = a.themes.filter((k) => t.stTopicNames[k]).map((k) => `<span class="chip">${esc(t.stTopicNames[k])}</span>`).join('') + (a.star ? `<span class="chip s">${esc(a.star)}</span>` : '') + (a.club && a.club !== a.star ? `<span class="chip s">${esc(a.club)}</span>` : '');
  const essential = `<div class="box stess"><div class="lbl">${t.stEssential}</div><dl><dt>${t.stSource}</dt><dd><a href="${esc(n.lien)}" target="_blank" rel="nofollow noopener noreferrer">${esc(n.source)} ↗</a></dd><dt>${t.stPublished}</dt><dd>${esc(date)} · ${esc(timeAgo(rc, n.date))}</dd>${topics ? `<dt>${t.stTopics}</dt><dd>${topics}</dd>` : ''}</dl><p class="note">${t.stEvery}</p></div>`;
  const factHtml = n.fait ? `<p class="stfact">${esc(t.fact(Object.assign({ lien: n.lien, source: n.source }, n.fait)).replace(/ · $/, ''))}</p>` : '';
  const excerpt = n.resume ? `<blockquote class="stq"><p>« ${esc(n.resume)} »</p><cite>${t.stSource} <b>${esc(n.source)}</b></cite></blockquote>` : '';
  const out = `<a class="more-btn stout" href="${esc(n.lien)}" target="_blank" rel="nofollow noopener noreferrer">${t.stRead(esc(n.source))} <i aria-hidden="true">↗</i></a>`;
  const notes = (m) => (m.prono && m.prono.notes && (m.prono.notes.dom || m.prono.notes.ext)
    ? `<div class="two">${[[m.domicile.nomCourt, m.prono.notes.dom], [m.exterieur.nomCourt, m.prono.notes.ext]].map(([nm, d]) => (d ? `<div><b style="font-family:var(--fd);font-size:17px">${esc(nm)}</b><ul class="ck"><li>${esc(t.notesAtk(d.attaque))}</li><li>${esc(t.notesDef(d.defense))}</li></ul></div>` : '')).join('')}</div>`
    : '');
  const ours = (matches || []).length
    ? `<div class="box"><div class="lbl">${t.stOurs}</div><p class="note" style="margin:8px 0">${t.stOursP}</p><div class="oml">${matches.map((m) => `<a class="om" href="${rc.u('match', m)}"><b>${esc(titleOf(m))}</b><span class="pk">${m.prono && m.prono.principal && m.prono.visible !== false ? `${esc(pickLabel(rc, m))} · ${pct(rc, m.prono.principal.confiance)}${isFragile(m) ? ` · ⚠ ${t.fragileLbl}` : ''}` : esc(t.inPrep)}</span><span class="more sm">${t.pfDetails} <i aria-hidden="true">›</i></span></a>`).join('')}</div>${notes(first)}</div>`
    : '';
  const rel = (related || []).length ? `<div class="box"><div class="lbl">${t.stMore}</div><div class="nwl">${related.map((x) => newsLink(rc, x)).join('')}</div>${newsAllBtn(rc)}</div>` : '';
  const more = !ours && (flash || []).length
    ? `<div class="box"><div class="lbl">${t.stFlash}</div><div class="oml">${flash.map((m) => `<a class="om" href="${rc.u('match', m)}"><b>${esc(titleOf(m))}</b><span class="pk">${esc(pickLabel(rc, m))} · ${pct(rc, m.prono.principal.confiance)}</span><span class="more sm">${t.pfDetails} <i aria-hidden="true">›</i></span></a>`).join('')}</div></div>`
    : '';
  const pf = recap ? `<div class="box"><div class="lbl">${t.pfTitle}</div>${recapCard(rc, recap)}<a class="more-btn" href="${rc.u('news')}">${t.pfSeeAll} <i aria-hidden="true">→</i></a></div>` : '';
  const wa = `https://wa.me/?text=${encodeURIComponent(`${n.titre} ${C.url(rc, path)}`)}`;
  const body = `<div class="wrap"><nav class="crumb" aria-label="${esc(t.crumb)}"><a href="${rc.u('home')}">${esc(rc.site.nom)}</a> › <a href="${rc.u('news')}">${t.newsTitle}</a> › ${esc(n.source)}</nav>` +
    `<div class="layout"><div class="col"><article class="art" data-news="${esc(n.id)}">${media}<h1>${esc(n.titre)}</h1><p class="meta">${esc(date)} · ${t.stSource} ${esc(n.source)} · <span class="nvues" data-n="${Number(n.vues) || 0}" data-one="${esc(t.stReads(1).replace(/^1 /, ''))}" data-many="${esc(t.stReads(2).replace(/^2 /, ''))}"${n.vues > 0 ? '' : ' hidden'}>👁 ${t.stReads(Number(n.vues) || 0)}</span></p>${factHtml}${excerpt}${out}${C.sponsorBox(rc, 'actus')}${essential}` +
    `<p class="note">${t.stNote(esc(n.source))}</p>${adResponsive(rc, 'haut', 'ad-top')}${ours}${adSlot(rc, 'native', { cls: 'ad-nat', variant: '' })}${more}${mobRect(rc)}${rel}${adSlot(rc, 'native', { cls: 'ad-nat', variant: '' })}${pf}${aflCard(rc, 'actu', 0)}` +
    `<div class="sh"><a class="wa" href="${wa}" target="_blank" rel="noopener">${t.pfShare}</a><button type="button" data-copy="${esc(C.url(rc, path))}">${t.copyLink}</button></div><p class="note">${t.pfDisclaimer}</p></article>${listEnd(rc, 'actu-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  // page d'accompagnement : utile aux lecteurs, mais l'article de référence est celui de la source : pas d'indexation
  return { title: `${n.titre} · ${rc.site.nom}`, description: t.stDesc(n.source), path, alternates: alts(rc, 'article', { slug: `info-${n.id}` }), body, active: 'actus', noindex: true };
}

/** Page « analyse complète » : tout pour préparer un coupon. */
function details(rc, { m, formH, formA, h2h, rates, pool }) {
  const t = rc.t;
  const p = m.prono;
  const path = rc.u('analysis', m);
  const titre = titleOf(m);
  const lgName = leagueName(rc, m);
  const byFam = {};
  for (const x of p.marches) (byFam[x.famille] = byFam[x.famille] || []).push(x);
  const fams = FAMILLES_ORDRE.filter((f) => byFam[f]);
  const famSection = (f) => `<section class="fam" data-fam="${esc(famLabel(rc, f))}"><h3>${esc(famLabel(rc, f))}</h3>${byFam[f].sort((a, b) => b.pct - a.pct).map((x) => { const rate = rates && rates[x.cle.replace(/[.:]/g, '_')]; return `<div class="fr"><span>${esc(betLabel(rc, m, x))}${rate ? ` <small class="note">${esc(t.realOn(rate.reel, rate.n))}</small>` : ''}</span><b class="num ${lvlClass(x.pct)}">${pct(rc, x.pct)}</b><span class="pill ${FIAB_CLS[x.fiabilite]}">${t.fiab[x.fiabilite]}</span>${addBtn(rc, m, x)}</div>`; }).join('')}</section>`;
  // résultat et buts d'abord ; le reste (mi-temps, handicap, score, corners, tirs, cartons, spéciaux) derrière « Voir les paris avancés »,
  // avec en tête l'annonce la plus rémunératrice. Le contenu reste dans la page (balise details) : lisible sans JavaScript et par les moteurs.
  const MAIN_FAMS = ['Résultat', 'Buts'];
  const mainHtml = fams.filter((f) => MAIN_FAMS.includes(f)).map(famSection).join('');
  const advFams = fams.filter((f) => !MAIN_FAMS.includes(f));
  const advHtml = advFams.length ? `<details class="adv" id="pf-adv"><summary><b>${t.advSummary}</b><small>${t.advHint}</small></summary>${adResponsive(rc, 'avance', 'ad-avance')}${advFams.map(famSection).join('')}</details>` : '';
  const famHtml = mainHtml + advHtml;
  const toc = Object.entries(t.tocItems);
  const tocLinks = toc.map(([id, l]) => `<a href="#d-${id}">${l}</a>`).join('');
  const tocm = toc.map(([id, l]) => `<a class="chip" href="#d-${id}">${l}</a>`).join('');
  const sugg = suggestions(rc, pool, false);
  const cal = p.marches.filter((x) => rates && rates[x.cle.replace(/[.:]/g, '_')]).slice(0, 6);
  const calHtml = cal.length ? `<div class="tw"><table class="t"><thead><tr><th>${t.bet}</th><th>${t.announced}</th><th>${t.real}</th><th>${t.matches}</th></tr></thead><tbody>${cal.map((x) => { const r = rates[x.cle.replace(/[.:]/g, '_')]; return `<tr><td>${esc(betLabel(rc, m, x))}</td><td class="num">${pct(rc, r.annonce)}</td><td class="num">${pct(rc, r.reel)}</td><td class="num">${r.n}</td></tr>`; }).join('')}</tbody></table></div>`
    : `<p class="note" style="margin-top:8px">${t.notEnough} <a href="${rc.u('bilan')}" style="color:var(--cy)">${t.navBilan}</a>.</p>`;
  const sec = (id, title, inner) => `<div class="box dsec" id="d-${id}"><div class="lbl">${title}</div>${inner}</div>`;
  // ce que l'IA a appris de chaque équipe (notes), seulement si le calcul les a utilisées pour ce match
  const teamNotes = (name, d) => (d ? `<div><b style="font-family:var(--fd);font-size:18px">${esc(name)}</b><ul class="ck"><li>${esc(t.notesAtk(d.attaque))}</li><li>${esc(t.notesDef(d.defense))}</li>${t.notesEvol(d.evolAttaque, d.evolDefense) ? `<li>${esc(t.notesEvol(d.evolAttaque, d.evolDefense))}</li>` : ''}</ul></div>` : '');
  const notesHtml = p.notes && (p.notes.dom || p.notes.ext) ? sec('notes', t.notesTitle, `<p class="note" style="margin:8px 0">${t.notesP}</p><div class="two">${teamNotes(m.domicile.nomCourt, p.notes.dom)}${teamNotes(m.exterieur.nomCourt, p.notes.ext)}</div>`) : '';
  const body = `<div class="wrap"><nav class="crumb" aria-label="${esc(t.crumb)}"><a href="${rc.u('day', 'aujourdhui')}">Football</a> › <a href="${rc.u('league', m.leagueSlug)}">${esc(lgName)}</a> › <a href="${rc.u('match', m)}">${esc(titre)}</a> › ${t.fullAnalysis}</nav>` +
    `<div class="layout"><div class="col"><div class="tocm" aria-label="${esc(t.toc)}">${tocm}</div>` +
    `<div class="dh dsec" id="d-resume"><h1>${t.detH1(esc(titre))}</h1><div class="strip"><div><span class="k">${t.prediction}</span><b style="color:var(--flash)">${esc(pickLabel(rc, m))}</b></div><div><span class="k">${t.confidence}</span><b class="num" style="color:var(--ok)">${pct(rc, p.principal.confiance)}</b></div><div><span class="k">${t.likely}</span><b class="num">${esc(p.scoreProbable)}</b></div><div><span class="k">${t.kickoff}</span><b class="num">${esc(dateCourte(m.coupDEnvoi, rc.lang))} · ${timeEl(rc, m.coupDEnvoi)}</b></div></div>` +
    `<p class="note" style="margin-top:8px">${t.detIntro}</p></div>` +
    `${adResponsive(rc, 'verdict', 'ad-verdict')}` +
    sec('paris', t.allBets, `<p class="note" style="margin:8px 0 10px">${t.allBetsP}</p><div class="mk" id="pf-fams" hidden></div>${famHtml}<p class="note" style="margin-top:10px">${t.reliabilityNote}</p>`) +
    adSlot(rc, 'fiche_native', { cls: 'ad-nat' }) +
    (p.comparatif && p.comparatif.length ? sec('stats', t.compare, `<p class="note" style="margin:8px 0 2px">${t.compareP(esc(m.domicile.nomCourt), esc(m.exterieur.nomCourt))}</p>${p.comparatif.map((r) => cmpRow(rc, r)).join('')}`) : '') +
    notesHtml +
    sec('forme', t.form, `<div class="two"><div><b style="font-family:var(--fd);font-size:18px">${esc(m.domicile.nomCourt)} · ${t.last5}</b>${formList(rc, formH)}</div><div><b style="font-family:var(--fd);font-size:18px">${esc(m.exterieur.nomCourt)} · ${t.last5}</b>${formList(rc, formA)}</div></div>`) +
    aflCard(rc, 'details', 0) +
    mobRect(rc) +
    (h2h && h2h.length ? sec('h2h', t.h2h, h2hTable(rc, h2h)) : '') +
    sec('fiab', t.ourResults, `<p class="note" style="margin:8px 0">${t.ourResultsP}</p>${calHtml}`) +
    `${adResponsive(rc, 'haut', 'ad-top')}` + adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) +
    (sugg ? sec('coupon', t.readyCoupons, `<div class="sg">${sugg}</div><p class="note" style="margin-top:8px">${t.readyCouponsP}</p><a class="more-btn" href="${rc.u('coupon')}">${t.flashCouponsBtn} <i aria-hidden="true">→</i></a>`) : '') +
    sec('avant', t.beforeValidate, `<ul class="ck">${t.checklist.map((x) => `<li>${esc(x)}</li>`).join('')}<li>${esc(t.checklistLast)} <a href="${rc.u('legal', 'jeu-responsable')}" style="color:var(--cy)">${t.responsible}</a>.</li></ul>`) +
    `<div class="sh"><a class="wa" href="https://wa.me/?text=${encodeURIComponent(`${t.waAnalysis(titre)} ${C.url(rc, path)}`)}" target="_blank" rel="noopener">${t.shareAnalysis}</a><button type="button" data-copy="${esc(C.url(rc, path))}">${t.copyLink}</button></div>` +
    `<p class="note">${t.detDisclaimer}</p></div>` +
    `<aside class="side"><div class="sticky"><div class="box toc"><div class="lbl">${t.toc}</div><div style="margin-top:8px">${tocLinks}</div></div>${adSlot(rc, 'colonne_rect', { cls: 'ad-rect', variant: 'dk' })}${adSlot(rc, 'colonne_tall', { cls: 'ad-tall', variant: 'dk' })}</div></aside></div></div>` +
    jsonScript('pf-match', matchJson(rc, m));
  return { title: t.detTitle(titre), description: t.detDesc(titre, lgName, p.marches.length), path, alternates: alts(rc, 'analysis', m), body, ld: sportsEvent(rc, m), active: 'football' };
}

/** Bilan public : taux de réussite automatique. */
const { safeKey: learnKey } = require('../engine/learn');

/** Bloc « Ce que l'IA a appris » : corrections actuelles du moteur, en langage simple. */
function learningBox(rc, L) {
  if (!L) return '';
  const t = rc.t;
  if (!L.actif) return `<div class="box"><div class="lbl">${t.learnTitle}</div><p class="note" style="margin-top:8px">${esc(t.learnWait(L.suivis || 0, L.seuil))}</p></div>`;
  const famName = (k) => FAMILLES_ORDRE.find((f) => learnKey(f) === k) || String(k).replace(/_/g, ' ');
  const lines = L.familles.map((f) => t.learnFam(famLabel(rc, famName(f.nom)), f.ecart));
  if (L.buts) lines.push(t.learnGoals(L.buts.domicile, L.buts.exterieur));
  return `<div class="box"><div class="lbl">${t.learnTitle}</div><p class="note" style="margin:8px 0">${t.learnIntro}</p>` +
    (lines.length ? `<ul class="ck">${lines.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : `<p>${esc(t.learnNone)}</p>`) + '</div>';
}

/** Bilan : ce que l'IA a appris de ses propres coupons (réussite des sélections par type de pari, correction appliquée aux coupons suivants). */
function couponLearningBox(rc, L) {
  if (!L) return '';
  const t = rc.t;
  const head = `<div class="lbl">${t.cLearnTitle}</div><p class="note" style="margin:8px 0">${t.cLearnIntro}</p>`;
  if (!L.actif) return `<div class="box">${head}<p>${esc(t.cLearnWait(L.n || 0, CL_MIN))}</p></div>`;
  const rows = Object.entries(L.familles || {}).sort((a, b) => b[1].n - a[1].n).map(([name, f]) => {
    const pts = Math.round(f.bias * 100);
    return `<li>${esc(t.cLearnRow(famLabel(rc, name), f.reel, f.annonce, f.n, pts))}</li>`;
  });
  return `<div class="box">${head}${rows.length ? `<ul class="ck">${rows.join('')}</ul>` : ''}<p class="note" style="margin-top:8px">${esc(t.cLearnGlobal(L.n, Math.round((L.global || 0) * 100)))}</p></div>`;
}

const LEVEL_KEY = { prudent: 'prudent', equilibre: 'balanced', audacieux: 'bold' };
const STATUS_ICON = { gagne: '✅', perdu: '❌', ouvert: '•', annule: '↺' };

/** Un coupon archivé : niveau, probabilité annoncée, sélections avec leur résultat. */
function archivedCoupon(rc, c) {
  const t = rc.t;
  const stLabel = { gagne: t.couponWon, perdu: t.couponLost, ouvert: t.couponOpen, annule: t.couponVoid }[c.statut];
  const lines = c.selections.map((s) => {
    const m = { domicile: { nomCourt: s.dom }, exterieur: { nomCourt: s.ext } };
    const icon = s.ok === true ? '✅' : s.ok === false ? '❌' : '•';
    return `<li><span aria-hidden="true">${icon}</span><a href="${rc.u('match', s)}"><b>${esc(s.titre)}</b><em>${esc(betLabel(rc, m, { cle: s.key, libelle: s.libelle }))}</em></a></li>`;
  }).join('');
  return `<div class="ac ac-${c.statut}"><div class="ac-h"><b>${esc(t[LEVEL_KEY[c.nom]] || c.nom)} · ${c.selections.length} ${t.selections}</b><span class="pill ${c.statut === 'gagne' ? 'g' : c.statut === 'perdu' ? 'r' : ''}">${STATUS_ICON[c.statut]} ${esc(stLabel)}</span></div>` +
    `<small>${esc(t.couponOf(dateCourte(c.jour + 'T12:00:00Z', rc.lang)))} · ${esc(t.couponProb(Math.round(c.prob * 100)))} · ${esc(t.bcOddsCoupon(oddsOf(rc, c.prob)))}</small><ul class="al">${lines}</ul></div>`;
}

/** Accueil : derniers coupons gagnants, uniquement s'il y en a eu récemment, avec le taux global à côté. */
function exploitsBox(rc, coupons) {
  if (!coupons || !coupons.length) return '';
  const t = rc.t;
  const since = new Date(new Date(rc.now).getTime() - 14 * 864e5).toISOString().slice(0, 10);
  const wins = coupons.filter((c) => c.statut === 'gagne' && c.jour >= since).slice(0, 3);
  if (!wins.length) return '';
  const s = summarizeCoupons(coupons);
  return `<div class="lbl" style="margin-top:6px">${t.exploitTitle}</div><div class="box"><div class="acs">${wins.map((c) => archivedCoupon(rc, c)).join('')}</div>` +
    `<p class="note" style="margin:10px 0 8px">${esc(t.exploitP(s.gagnes, s.n, s.taux, 30))}</p><a class="more-btn" href="${rc.u('bilan')}#coupons">${t.exploitBtn} <i aria-hidden="true">→</i></a></div>`;
}

/** Bilan : résultats par niveau puis tous les coupons récents, gagnés ou perdus. */
function couponHistoryBox(rc, coupons) {
  if (!coupons || !coupons.length) return '';
  const t = rc.t;
  const s = summarizeCoupons(coupons);
  const tiers = ['prudent', 'equilibre', 'audacieux'].filter((k) => s.parNiveau[k] && s.parNiveau[k].n).map((k) => {
    const v = s.parNiveau[k];
    return `<div class="ctr"><div class="row"><span>${esc(t[LEVEL_KEY[k]])}</span><div class="tk"><i style="width:${v.taux}%"></i></div><span class="num">${v.taux}\u00a0%</span></div><small>${esc(t.couponTierRow(v.gagnes, v.n, v.taux, v.annonce))}</small></div>`;
  }).join('');
  return `<div class="box" id="coupons"><div class="lbl">${t.couponHistTitle}</div><p class="note" style="margin:8px 0">${t.couponHistP}</p>` +
    (tiers ? `<div class="hb">${tiers}</div>` : `<p>${t.couponNoSettled}</p>`) + `<div class="acs" style="margin-top:12px">${coupons.slice(0, 24).map((c) => archivedCoupon(rc, c)).join('')}</div><a class="more-btn" href="${rc.u('bilancoupons')}">${t.bcLinkBtn} <i aria-hidden="true">→</i></a></div>`;
}

function bilan(rc, { s30, weeks, recent, leagues, familles, learning, coupons, signaux, news, couponLearn }) {
  const t = rc.t;
  const W = 560, H = 140;
  const pts = weeks.map((w) => w.taux);
  let svg = '';
  if (pts.length >= 2) {
    const lo = Math.max(0, Math.min(...pts, 50) - 5), hi = Math.min(100, Math.max(...pts, 70) + 5);
    const x = (i) => 30 + (i * (W - 60)) / (pts.length - 1);
    const y = (v) => H - 22 - ((v - lo) / (hi - lo)) * (H - 44);
    const path = pts.map((v, i) => `${i ? 'L' : 'M'}${x(i).toFixed(1)} ${y(v).toFixed(1)}`).join(' ');
    svg = `<svg class="spark" viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(t.weeklyAria)}"><path d="${path} L${x(pts.length - 1)} ${H - 22} L${x(0)} ${H - 22} Z" fill="rgba(43,213,118,.12)"/><path d="${path}" fill="none" stroke="#2BD576" stroke-width="2.5" stroke-linejoin="round"/>` +
      pts.map((v, i) => `<circle cx="${x(i)}" cy="${y(v)}" r="${i === pts.length - 1 ? 5 : 3}" fill="${i === pts.length - 1 ? '#2BD576' : '#0F1626'}" stroke="#2BD576" stroke-width="2"/>`).join('') +
      weeks.map((w, i) => `<text x="${x(i)}" y="${H - 4}" text-anchor="middle" fill="#8E9AB8" font-size="11">${t.weekPrefix}${esc(w.semaine.split('-W')[1])}</text>`).join('') +
      `<text x="${x(pts.length - 1)}" y="${y(pts[pts.length - 1]) - 10}" text-anchor="middle" fill="#2BD576" font-size="13" font-weight="700">${pts[pts.length - 1]}%</text></svg>`;
  }
  const row = (l, v, n) => `<div class="row"><span>${esc(l)}</span><div class="tk"><i style="width:${v == null ? 0 : v}%"></i></div><span class="num">${v == null ? '–' : pct(rc, v)} · ${n}</span></div>`;
  const empty = !s30 || !s30.n;
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero">${bilanTabs(rc, 'p')}<h1>${t.bilanH1}</h1><p>${t.bilanP}</p></div>` +
    (empty ? `<div class="box"><p><b>${t.bilanEmptyB}</b></p><p class="note" style="margin-top:6px">${t.bilanEmptyP}</p></div>` :
      `<div class="kpis"><div class="kpi"><small>${t.kpiRate}</small><b class="g num">${pct(rc, s30.taux)}</b></div><div class="kpi"><small>${t.kpiN}</small><b class="num">${s30.n}</b></div><div class="kpi"><small>${t.kpiOk}</small><b class="g num">${s30.ok}</b></div><div class="kpi"><small>${t.kpiKo}</small><b class="r num">${s30.ko}</b></div></div>` +
      (svg ? `<div class="box"><div class="lbl">${t.weekly}</div>${svg}</div>` : '') + adResponsive(rc, 'haut', 'ad-top') +
      (s30.parConfiance.length ? `<div class="box"><div class="lbl">${t.byConf}</div><div class="hb">${s30.parConfiance.map((r) => row(t.confRange(r.k), r.taux, r.n)).join('')}</div><p class="note" style="margin-top:10px">${t.byConfNote}</p></div>` : '') +
      (leagues.length ? `<div class="box"><div class="lbl">${t.byLeague}</div><div class="hb">${leagues.map((l) => row(l.nom, l.taux, l.n)).join('')}</div></div>` : '') +
      (familles.length ? `<div class="box"><div class="lbl">${t.byFamily}</div><div class="hb">${familles.map((f) => `<div class="row"><span>${esc(famLabel(rc, f.k.replace(/_/g, ' ')))}</span><div class="tk"><i style="width:${f.taux == null ? 0 : f.taux}%"></i></div><span class="num">${esc(t.famRow(f.taux, f.annonce))}</span></div>`).join('')}</div><p class="note" style="margin-top:10px">${t.byFamilyNote}</p></div>` : '')) +
    couponsBilanLink(rc, coupons) + couponHistoryBox(rc, coupons) + couponLearningBox(rc, couponLearn) + signalBox(rc, signaux) + adSlot(rc, 'native', { cls: 'ad-nat', variant: '' }) + learningBox(rc, learning) + mobRect(rc) +
    (recent.length ? `<div class="box"><div class="lbl">${t.lastResults}</div><div class="rl">${recent.map((m) => `<a href="${rc.u('match', m)}"><span>${m.resultat.reussi === true ? '✅' : m.resultat.reussi === false ? '❌' : '•'}</span><span>${esc(m.domicile.nomCourt)} ${m.resultat.scoreDom}-${m.resultat.scoreExt} ${esc(m.exterieur.nomCourt)}<br><em>${t.ourPick}${colon(rc)} ${esc(m.prono ? pickLabel(rc, m) : '–')}</em></span><em>${esc(dateCourte(m.coupDEnvoi, rc.lang))}</em><i class="chev" aria-hidden="true">›</i></a>`).join('')}</div></div>` : '') +
    `${newsStrip(rc, news)}${listEnd(rc, 'bilan-fin')}</div>${sideColumn(rc, {})}</div></div>`;
  return { title: t.bilanTitle, description: t.bilanDesc, path: rc.u('bilan'), alternates: alts(rc, 'bilan'), body, active: 'bilan' };
}

/** Page coupon : composition côté navigateur, avec coupons proposés rendus côté serveur. */
function couponPage(rc, { pool, news }) {
  const t = rc.t;
  const sugg = suggestions(rc, pool, true);
  const data = pool.slice(0, 16).map((m) => ({
    id: m.id, nom: titleOf(m), ligue: leagueName(rc, m), t: m.coupDEnvoi, slug: rc.u('analysis', m),
    marches: m.prono.marches.filter((x) => x.fiabilite !== 'faible' && x.pct >= 50 && x.pct < 97).map((x) => ({ k: x.cle, l: betLabel(rc, m, x), f: famLabel(rc, x.famille), p: x.pct, r: x.fiabilite[0] })),
    matrice: unpackMatrix(m.prono.matrice),
  }));
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero"><h1>${t.couponH1}</h1><p>${t.couponP}</p></div>${C.sponsorBox(rc, 'coupon')}${adResponsive(rc, 'haut', 'ad-top')}` +
    `<div class="box"><div class="lbl">${t.proposed}</div><div class="sg">${sugg || `<p class="note">${t.proposedEmpty}</p>`}</div><p class="note" style="margin-top:8px">${t.neverWeak}</p></div>` +
    `${adResponsive(rc, 'fin', 'ad-end')}${channelBanner(rc, 'coupon')}` +
    `<div id="pf-coupon"><noscript><div class="box"><p>${t.noJs}</p></div></noscript></div>${newsStrip(rc, news)}${adSlot(rc, 'fiche_native', { cls: 'ad-nat' })}${C.shareBox(rc, 'coupon')}${C.mailBox(rc, 'coupon')}<p class="note">${t.couponDisclaimer}</p></div>` +
    `<aside class="side"><div class="sticky"><div class="cp" id="pf-cpanel"></div>${adSlot(rc, 'colonne_rect', { cls: 'ad-rect', variant: 'dk' })}${aflCard(rc, 'coupon', 0)}</div></aside></div></div>${jsonScript('pf-pool', data)}`;
  return { title: t.couponTitle, description: t.couponDesc, path: rc.u('coupon'), alternates: alts(rc, 'coupon'), body, active: 'coupon' };
}

function notFound(rc) {
  const t = rc.t;
  const body = `<div class="wrap"><div class="layout"><div class="col"><div class="hero"><h1>${t.nfH1}</h1><p>${t.nfP}</p></div><div class="sh"><a class="btn" href="${rc.u('day', 'aujourdhui')}">${t.nfToday}</a><a class="btn sec" href="${rc.u('bilan')}">${t.navBilan}</a></div></div></div></div>`;
  return { title: t.nfTitle, description: t.nfP, path: rc.u('404'), body, noindex: true };
}

/** Regroupe les jours du bilan par semaine ISO (taux par semaine) pour le graphique. */
function weeklyRates(days) {
  const by = new Map();
  for (const d of days) {
    if (!d.delta) continue;
    const w = isoWeek(new Date(d.jour + 'T12:00:00Z'));
    by.set(w, (by.get(w) || []).concat(d.delta));
  }
  return [...by.entries()].sort().map(([w, deltas]) => { const s = summarize(deltas); return { semaine: w, label: 'S' + w.split('-W')[1], taux: s.taux, n: s.n }; }).filter((x) => x.taux != null);
}

module.exports = { newsIndex, newsAll, couponsBilan, notifPage, article, story, recapCard, home, day, league, match, details, bilan, couponPage, notFound, topFlash, weeklyRates, solidMarkets, moreMarkets, matchJson, FAMILLES_ORDRE, labels };
