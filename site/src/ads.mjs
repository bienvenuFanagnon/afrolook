// Afrolook Ads : pages de la régie publicitaire (annonceurs) : bloc de l'accueil, page /ads/ et espace annonceur /ads/espace/.
// Les annonces sont déposées sur le même système de pub que l'application (voir functions/src/ads/adsWeb.ts). Page FR seulement pour l'instant.
// L'audience affichée est un seul chiffre, ici : AUDIENCE (nos plateformes + partenaires + groupes et canaux des partageurs ; texte fixe, plus aucun calcul : décision du propriétaire le 17/11/2026).

import { catOptions, catChecks, rulesHtml, RULES } from './ads_data.mjs';
import { simulatorSection, channelMocks, trustSection, networkSection, stepsSection, waPhone } from './ads_campaign.mjs';
import { formatsSection } from './ads_formats.mjs';
import { adminNav } from './adminnav.mjs';

export const AUDIENCE = 'plus de 3 millions';
export const AUDIENCE_EN = 'over 3 million';

const IC = {
  chat: 'M20 2H4a2 2 0 00-2 2v18l4-4h14a2 2 0 002-2V4a2 2 0 00-2-2z',
  call: 'M6.6 10.8a15.1 15.1 0 006.6 6.6l2.2-2.2a1 1 0 011-.25 11.4 11.4 0 003.6.6 1 1 0 011 1V20a1 1 0 01-1 1A17 17 0 013 4a1 1 0 011-1h3.5a1 1 0 011 1c0 1.25.2 2.45.6 3.6a1 1 0 01-.25 1z',
  share: 'M18 16.1a3 3 0 00-2 .8l-7.1-4.2a3.2 3.2 0 000-1.4L16 7.2A3 3 0 1015 5a3 3 0 00.1.7L8 9.9a3 3 0 100 4.2l7.2 4.2a2.8 2.8 0 00-.1.7 2.9 2.9 0 102.9-2.9z',
  calendar: 'M19 4h-1V2h-2v2H8V2H6v2H5a2 2 0 00-2 2v14a2 2 0 002 2h14a2 2 0 002-2V6a2 2 0 00-2-2zm0 16H5V9h14v11z',
  globe: 'M12 2a10 10 0 100 20 10 10 0 000-20zm6.9 9h-3.2a15.7 15.7 0 00-1.4-5.2A8 8 0 0118.9 11zM12 4c.9 1.2 1.6 3.2 1.9 7h-3.8c.3-3.8 1-5.8 1.9-7zM4.1 13h3.2c.2 1.9.7 3.7 1.4 5.2A8 8 0 014.1 13zm3.2-2H4.1a8 8 0 014.6-5.2A15.7 15.7 0 007.3 11zM12 20c-.9-1.2-1.6-3.2-1.9-7h3.8c-.3 3.8-1 5.8-1.9 7zm3.3-1.8c.7-1.5 1.2-3.3 1.4-5.2h3.2a8 8 0 01-4.6 5.2z',
  phone: 'M17 1H7a2 2 0 00-2 2v18a2 2 0 002 2h10a2 2 0 002-2V3a2 2 0 00-2-2zm0 18H7V5h10v14z',
  rocket: 'M12 2c3.3 2 5 5.3 5 9 0 1.6-.4 3.1-1 4.4L18 18l-3 1-1.2-1.8H10.2L9 19l-3-1 2-2.6A9.8 9.8 0 017 11c0-3.7 1.7-7 5-9zm0 6a2 2 0 100 4 2 2 0 000-4z',
  poster: 'M5 3h14a2 2 0 012 2v14a2 2 0 01-2 2H5a2 2 0 01-2-2V5a2 2 0 012-2zm1 12l3-4 2.3 3 3.2-4.2L19 15H6z',
  bag: 'M18 6h-2a4 4 0 00-8 0H6a2 2 0 00-2 2v11a2 2 0 002 2h12a2 2 0 002-2V8a2 2 0 00-2-2zm-6-2a2 2 0 012 2h-4a2 2 0 012-2z',
  check: 'M9 16.2L4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4z',
  gift: 'M20 7h-2.2A3 3 0 0012 4.2 3 3 0 006.2 7H4a1 1 0 00-1 1v3a1 1 0 001 1v7a2 2 0 002 2h12a2 2 0 002-2v-7a1 1 0 001-1V8a1 1 0 00-1-1zM15 5a1 1 0 110 2h-3a2 2 0 013-2zM9 5a1 1 0 011 2H9a1 1 0 010-2zm2 15H6v-7h5v7zm7 0h-5v-7h5v7z',
  eye: 'M12 5C7 5 2.7 8.1 1 12c1.7 3.9 6 7 11 7s9.3-3.1 11-7c-1.7-3.9-6-7-11-7zm0 11a4 4 0 110-8 4 4 0 010 8zm0-6.4a2.4 2.4 0 100 4.8 2.4 2.4 0 000-4.8z',
  click: 'M9 2v14l3.5-3.5L16 20l2.5-1-3.5-7.5H20L9 2z',
  video: 'M17 10.5V7a1 1 0 00-1-1H4a1 1 0 00-1 1v10a1 1 0 001 1h12a1 1 0 001-1v-3.5l4 4v-11l-4 4z',
  layers: 'M12 2L1 8l11 6 9-4.9V17h2V8L12 2zM5 13.2v4L12 21l7-3.8v-4L12 17l-7-3.8z',
  bell: 'M12 22c1.1 0 2-.9 2-2h-4c0 1.1.9 2 2 2zm6-6v-5c0-3.1-1.6-5.6-4.5-6.3V4a1.5 1.5 0 00-3 0v.7C7.6 5.4 6 7.9 6 11v5l-2 2v1h16v-1l-2-2z',
  banner: 'M3 6h18a1 1 0 011 1v6a1 1 0 01-1 1H3a1 1 0 01-1-1V7a1 1 0 011-1zm2 2v4h14V8H5zm-3 8h20v2H2v-2z',
  card: 'M4 4h16a2 2 0 012 2v12a2 2 0 01-2 2H4a2 2 0 01-2-2V6a2 2 0 012-2zm0 2v6h16V6H4zm0 8v4h9v-4H4zm11 0v4h5v-4h-5z',
  arrow: 'M5 12h12.2l-5.6-5.6L13 5l8 8-8 8-1.4-1.4 5.6-5.6H5z',
  mail: 'M20 4H4a2 2 0 00-2 2v12a2 2 0 002 2h16a2 2 0 002-2V6a2 2 0 00-2-2zm0 4l-8 5-8-5V6l8 5 8-5v2z',
  shield: 'M12 1L3 5v6c0 5.5 3.8 10.7 9 12 5.2-1.3 9-6.5 9-12V5l-9-4zm-1 15l-4-4 1.4-1.4L11 13.2l5.6-5.6L18 9l-7 7z',
};
export const ico = (n, s = 22) => `<svg class="ico" width="${s}" height="${s}" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="${IC[n]}"/></svg>`;
export const G = '<svg width="20" height="20" viewBox="0 0 48 48" aria-hidden="true"><path fill="#FFC107" d="M43.6 20.1H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.1 7.9 3l5.7-5.7C34 6.1 29.3 4 24 4 13 4 4 13 4 24s9 20 20 20 20-9 20-20c0-1.3-.1-2.6-.4-3.9z"/><path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.1 7.9 3l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/><path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.5 39.6 16.2 44 24 44z"/><path fill="#1976D2" d="M43.6 20.1H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.6-.4-3.9z"/></svg>';

const stat = (big, label, note) => `<div class="adst"><b>${big}</b><span>${label}</span><small>${note}</small></div>`;

/** Téléphone : une annonce « Sponsorisé » dans le fil Afrolook, avec son bouton d'action. */
export const phone = (cap = '') => `<figure class="mkw"><div class="mkp"><div class="mk"><div class="mkb"><span>9:41</span><span class="mkn"></span><span>5G ▮</span></div>
<div class="mkab"><span>${ico('globe', 22)}</span><b class="logo">Afrolook</b><i></i><span>${ico('bell', 22)}</span></div>
<div class="mktabs2"><span class="on">✨ Pour toi</span><span>⚽ Sport</span><span>📅 Sorties</span></div>
<div class="admk"><div class="admk-top"><i class="admk-av" id="pv-av">K</i><span><b id="pv-name">Kofi Studio</b><small>Sponsorisé</small></span></div>
 <p class="admk-txt" id="pv-text">Ton site web professionnel en 7 jours, paiement Mobile Money accepté. 🚀</p>
 <div class="admk-img" id="pv-img"><img src="/img/card-collector.webp" alt=""></div>
 <div class="admk-cta"><span id="pv-link">kofistudio.com</span><b id="pv-btn">Visiter</b></div>
 <div class="admk-meta"><span>${ico('eye', 14)} 2 480</span></div></div>
<div class="admk admk2"><div class="admk-top"><i class="admk-av g">M</i><span><b>Maman Ama Cuisine</b><small>Sponsorisé</small></span></div><p class="admk-txt">Commandes de plats togolais livrés à Lomé.</p></div>
</div></div><figcaption>${cap}</figcaption></figure>`;

// ───────── bloc de l'accueil ─────────
const HOME = {
  fr: {
    kick: 'Afrolook Ads · Campagne WhatsApp', h: 'Fais partager ton annonce sur <em>WhatsApp, Telegram, Facebook…</em> partout en Afrique.',
    p: `Des partageurs validés publient ton annonce sur leurs statuts, groupes et canaux. Tu choisis l'audience, tu simules ton budget, et seules les visites valides sont comptées, avec un système anti-fraude. Ton annonce peut aussi être diffusée sur <b>Afrolook</b>, <b>SlashAtlas</b>, <b>Pronoflash</b> et <b>Épargne+</b> (<b><span data-aud>${AUDIENCE}</span> de personnes</b>), avec le budget de ton choix.`,
    pub: ['Tu as un site ou une application ?', 'Affiche les annonces Afrolook Ads chez toi : audience mesurée et comparée à ta déclaration, catégories d\'annonces choisies par toi, et 65 % du budget des annonces de l\'offre Réseau pour toi.', 'Devenir diffuseur', 'Documentation d\'intégration'],
    sh: ['Simule ton audience en 10 secondes', 'Entre ton budget : tu vois combien de personnes tu touches et combien de visites attendre sur ton lien.', 'Ouvrir le simulateur'],
    cta: 'Lancer une campagne', ghost: 'Annonce gratuite', s1: ['d\'audience', 'sur nos 4 plateformes'], s2: ['pour 1 000 personnes', 'partage à la visite, seules les visites valides sont comptées'], bar: 'Fais partager ton annonce sur WhatsApp, Telegram, Facebook', barBtn: 'Annoncer',
  },
  en: {
    kick: 'Afrolook Ads · WhatsApp campaign', h: 'Get your ad shared on <em>WhatsApp, Telegram, Facebook…</em> across Africa.',
    p: `Approved sharers post your ad on their statuses, groups and channels. You choose the audience, simulate your budget, and only valid visits are counted, with an anti-fraud system. Your ad can also run on <b>Afrolook</b>, <b>SlashAtlas</b>, <b>Pronoflash</b> and <b>Épargne+</b> (<b><span data-aud>${AUDIENCE_EN}</span> people</b>), with the budget of your choice.`,
    pub: ['Own a website or an app?', 'Show Afrolook Ads on it: measured audience compared with what you declared, ad categories chosen by you, and 65% of the Network offer budget for you.', 'Become a publisher', 'Integration guide'],
    sh: ['Simulate your audience in 10 seconds', 'Enter your budget: see how many people you reach and how many visits to expect on your link.', 'Open the simulator'],
    cta: 'Launch a campaign', ghost: 'Free ad', s1: ['audience', 'across our 4 platforms'], s2: ['per 1,000 people', 'share campaign, only valid visits are counted'], bar: 'Get your ad shared on WhatsApp, Telegram, Facebook', barBtn: 'Advertise',
  },
};
/** Menu commun aux pages Afrolook Ads : annonceur, diffuseur, documentation, règles, administration (aucun bouton : le lien « Administration » est ajouté par ads.js seulement quand le compte connecté est administrateur). */
// Support : contact WhatsApp de l'équipe (même numéro partout sur le site)
const SUPPORT_WA = '22871645403', SUPPORT_LABEL = '+228 71 64 54 03';
const waLink = (label, text, cls = 'adwa') => `<a class="${cls}" href="https://wa.me/${SUPPORT_WA}?text=${encodeURIComponent(text)}" target="_blank" rel="noopener">${label}</a>`;
const supportLine = (text, lead = 'Besoin d\'aide ?') => `<p class="adsupport">${lead} ${waLink('Écris-nous sur WhatsApp : ' + SUPPORT_LABEL, text)}</p>`;
export const adsSubnav = (active) => {
  const L = [['ads', '/ads/', 'Annoncer'], ['espace', '/ads/espace/', 'Espace annonceur'], ['diffuseur', '/ads/diffuseur/', 'Espace diffuseur'], ['docs', '/ads/diffuseur/documentation/', 'Documentation d\'intégration'], ['regles', '/ads/diffuseur/regles/', 'Règles des diffuseurs']];
  return `<nav class="adsnav" aria-label="Afrolook Ads"><div class="wrap">${L.map(([k, h, l]) => `<a href="${h}"${k === active ? ' aria-current="page"' : ''}>${l}</a>`).join('')}<span class="sp"></span>${waLink('Support WhatsApp', 'Bonjour, j\'ai besoin d\'aide sur Afrolook Ads.', 'adwa adwa-nav')}</div></nav>`;
};
export const adsNav = (lang) => (lang === 'fr' ? 'Annoncer' : 'Advertise');
export const adsBadge = () => 'WhatsApp';

export function adsHomeBlock(lang) {
  const t = HOME[lang], aud = lang === 'fr' ? AUDIENCE : AUDIENCE_EN;
  return `<section class="adhome"><div class="wrap adhome-g">
 <div class="adhome-l"><span class="adh-kick">${ico('gift', 16)} ${t.kick}</span>
  <h2>${t.h}</h2><p>${t.p}</p>
  <div class="cta"><a class="btn btn-primary adbig" href="/ads/espace/">${G} ${t.cta}</a></div>
  <a class="adshare" href="${lang === 'fr' ? '/ads/' : '/en/ads/'}#simulateur"><b>${t.sh[0]}</b><span>${t.sh[1]}</span><i>${t.sh[2]} →</i></a></div>
 <div class="adhome-r"><div class="adhome-st">${stat(`<span data-aud>${aud}</span>`, t.s1[0], t.s1[1])}${stat('500 F', t.s2[0], t.s2[1])}</div>
  <div class="adhome-pl"><span><img src="/img/logo.webp" width="22" height="22" alt=""> Afrolook</span><span><img src="/img/partners/slashatlas.webp" width="22" height="22" alt=""> SlashAtlas</span><span><img src="/img/partners/pronoflash.webp" width="22" height="22" alt=""> Pronoflash</span><span><img src="/img/partners/epargneplus.webp" width="22" height="22" alt=""> Épargne+</span></div></div>
<div class="wrap adhome-pub"><div><b>${t.pub[0]}</b><span>${t.pub[1]}</span></div><a class="btn btn-primary adbig" href="/ads/diffuseur/">${t.pub[2]}</a><a class="adlinkbtn" href="/ads/diffuseur/documentation/">${t.pub[3]} ${ico('arrow', 16)}</a></div>
</section>`;
}
export const adsBar = (lang) => `<div class="adbar"><div class="wrap">${ico('gift', 18)} <b>${HOME[lang].bar}</b><a class="btn btn-primary adsm" href="${lang === 'fr' ? '/ads/' : '/en/ads/'}">${HOME[lang].barBtn}</a></div></div>`;

// ───────── page /ads/ ─────────
export const ADS_META = {
  title: 'Afrolook Ads : annonces et campagnes WhatsApp, Telegram, Facebook',
  desc: 'Fais partager ton annonce sur WhatsApp, Telegram et Facebook par des partageurs validés en Afrique. Simule ton audience, suis tes visites. Annonces dans Afrolook et chez nos partenaires.',
};
export const PUB_META = { title: 'Espace diffuseur | Afrolook Ads', desc: 'Crée ton profil de diffuseur et ajoute tes sites et applications pour afficher les annonces Afrolook Ads.' };
const PARTNERS = [{ n: 'Afrolook', img: '/img/logo.webp' }, { n: 'SlashAtlas', img: '/img/partners/slashatlas.webp' }, { n: 'PronoFlash', img: '/img/partners/pronoflash.webp' }, { n: 'Épargne+', img: '/img/partners/epargneplus.webp' }];
const SECTORS = [['boutique', 'Boutique et commerce'], ['restauration', 'Restauration et alimentation'], ['mode', 'Mode et beauté'], ['services', 'Services aux particuliers et aux entreprises'], ['technologie', 'Technologie, applications, sites web'], ['immobilier', 'Immobilier et construction'], ['education', 'Éducation et formation'], ['sante', 'Santé et bien-être'], ['finance', 'Finance et assurance'], ['evenement', 'Événements, musique, spectacles'], ['medias', 'Médias et créateurs de contenu'], ['association', 'Association, ONG, institution'], ['autre', 'Autre']];
const PUB_CATS = [['actualites', 'Actualités et médias'], ['sport', 'Sport'], ['paris_sportifs', 'Pronostics et paris sportifs'], ['divertissement', 'Divertissement, musique, vidéo'], ['education', 'Éducation et formation'], ['finance', 'Finance, épargne, mobile money'], ['sante', 'Santé et bien-être'], ['boutique', 'Boutique et commerce en ligne'], ['technologie', 'Technologie et outils'], ['jeux', 'Jeux'], ['reseau_social', 'Réseau social et communauté'], ['emploi', 'Emploi et annonces'], ['religion', 'Religion et spiritualité'], ['jeunesse', 'Jeunesse et famille'], ['autre', 'Autre']];
export const ADMIN_META = { title: 'Administration de la régie | Afrolook Ads', desc: 'Annonceurs, diffuseurs, sites et applications : validation par l\'équipe Afrolook Ads.' };
export const SPACE_META = { title: 'Mon espace annonceur | Afrolook Ads', desc: 'Lance et suis tes campagnes de partage (WhatsApp, Telegram, Facebook) et tes annonces avec ton compte Google ; recharge ton solde annonceur.' };

const FAQ = [
  ['Comment est calculée l\'audience de ma campagne ?', 'Tu choisis le nombre de personnes à atteindre et tu paies cette audience (tarif affiché dans le simulateur). Elle est mesurée par de vraies ouvertures de ton lien suivi, partageur par partageur. La campagne se ferme dès que l\'audience choisie est atteinte, sans jamais dépasser ton budget.'],
  ['Combien de visites vais-je recevoir sur mon site ou mon application ?', 'Le simulateur donne une estimation à partir du taux de visite moyen constaté (environ 2 % de l\'audience, variable selon ton annonce). Nous ne promettons pas un nombre exact de visites : nous comptons et te montrons, en direct, les visites valides réellement reçues.'],
  ['Comment es-tu protégé contre la fraude ?', 'Chaque partageur a un lien personnel suivi. Doublons, auto-visites et robots sont écartés, les comportements suspects sont détectés et bloqués, les gains frauduleux sont retenus puis repris, et les fraudes ne sont jamais comptées pour toi. Les partageurs et les annonces sont validés par notre équipe.'],
  ['Comment je paie ma campagne ?', 'Avec ton solde annonceur, que tu recharges librement en FCFA par Mobile Money, ou par carte bancaire depuis l\'application (Google Play ou App Store). Une fois ton annonce validée, il n\'y a plus de remboursement : tu peux l\'arrêter et la relancer à tout moment. Si elle est refusée, annulée avant validation ou arrêtée par notre équipe, le budget non dépensé retourne sur ton solde.'],
  ['Y a-t-il une annonce gratuite ?', 'Non : toutes les annonces sont payantes. Tu choisis ton budget (dans Afrolook ou chez nos partenaires) ou l\'audience à atteindre (partage à la visite), payé depuis ton solde annonceur. Si ton annonce est refusée, annulée avant validation ou arrêtée par notre équipe, le budget non dépensé retourne sur ton solde.'],
  ['Qu\'est-ce que la Campagne Partage ?', 'Des personnes validées par notre équipe publient ton annonce sur leur statut WhatsApp, leurs groupes, Telegram, Facebook ou TikTok. Tu choisis le nombre de personnes à atteindre et tu paies cette audience. Seules les visites valides sont comptées : une visite par personne, sans doublon ni robot, et les fraudes sont écartées. Tu suis tes résultats dans ton espace annonceur.'],
  ['Faut-il créer un compte Afrolook Ads ?', 'Non. Ton compte Google suffit : pas de mot de passe de plus.'],
  ['Quelles annonces sont acceptées ?', 'Les entreprises, startups, sites web, applications, projets, événements et affiches. Chaque annonce est relue par notre équipe : les contenus trompeurs, illégaux ou choquants sont refusés.'],
  ['Où mon annonce est-elle diffusée ?', 'Selon les options que tu choisis : dans Afrolook, chez nos sites et applications partenaires, ou par le partage à la visite, dès qu\'elle est validée.'],
  ['Pendant combien de temps mon annonce reste-t-elle en ligne ?', 'Il n\'y a pas de durée à choisir : ton annonce est diffusée jusqu\'à ce que son budget soit dépensé. Tu peux l\'arrêter et la relancer à tout moment, sauf si notre équipe la bloque.'],
  ['Comment suivre mes résultats ?', 'Ton espace annonceur affiche les vues et les visites de chaque annonce, et tu reçois un e-mail à chaque palier de 100 vues.'],
];
export const adsFaqLd = { '@context': 'https://schema.org', '@type': 'FAQPage', mainEntity: FAQ.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) };

// ───────── page /en/ads/ (English) ─────────
export const ADS_META_EN = {
  title: 'Afrolook Ads: ads and campaigns on WhatsApp, Telegram and Facebook',
  desc: 'Get your ad shared on WhatsApp, Telegram and Facebook by approved sharers across Africa. Simulate your audience, track your visits. Ads in Afrolook and with our partners.',
};
export const adsSubnavEn = (active) => {
  const L = [['ads', '/en/ads/', 'Advertise'], ['espace', '/ads/espace/', 'Advertiser space'], ['diffuseur', '/ads/diffuseur/', 'Publisher space'], ['docs', '/ads/diffuseur/documentation/', 'Integration guide'], ['regles', '/ads/diffuseur/regles/', 'Publisher rules']];
  return `<nav class="adsnav" aria-label="Afrolook Ads"><div class="wrap">${L.map(([k, h, l]) => `<a href="${h}"${k === active ? ' aria-current="page"' : ''}>${l}</a>`).join('')}<span class="sp"></span>${waLink('WhatsApp support', 'Hello, I need help with Afrolook Ads.', 'adwa adwa-nav')}</div></nav>`;
};
const FAQ_EN = [
  ['How is my campaign audience calculated?', 'You choose the number of people to reach and you pay for that audience (rate shown in the simulator). It is measured by real openings of your tracked link, sharer by sharer. The campaign closes as soon as the audience you chose is reached, never exceeding your budget.'],
  ['How many visits will I get on my website or app?', 'The simulator gives an estimate based on the observed average visit rate (about 2% of the audience, varying with your ad). We do not promise an exact number of visits: we count and show you, live, the valid visits actually received.'],
  ['How are you protected against fraud?', 'Each sharer has a personal tracked link. Duplicates, self-visits and bots are discarded, suspicious behavior is detected and blocked, fraudulent earnings are held then taken back, and frauds are never counted for you. Sharers and ads are approved by our team.'],
  ['How do I pay for my campaign?', 'With your advertiser balance, which you top up freely in FCFA by Mobile Money or bank card. Once your ad is approved there is no refund: you can stop and restart it at any time. If it is refused, cancelled before approval or ended by our team, the unspent budget goes back to your balance.'],
  ['Is there a free ad?', 'No: all ads are paid. You choose your budget (in Afrolook or with our partners) or the audience to reach (share per visit), paid from your advertiser balance. If your ad is refused, cancelled before approval or ended by our team, the unspent budget goes back to your balance.'],
  ['What is a Share campaign?', 'People approved by our team post your ad on their WhatsApp status, groups, Telegram, Facebook or TikTok. You choose how many people to reach and you pay for that audience. Only valid visits are counted: one visit per person, no duplicates or bots, and frauds are discarded. You follow the results in your advertiser space.'],
  ['What are Afrolook jobs and tasks?', 'On Afrolook, registered people do simple paid tasks. One of them is sharing ads: each valid visit on their personal link earns them money. Their profile and audience are approved by our team before their first mission.'],
  ['Do I need an Afrolook Ads account?', 'No. Your Google account is enough: no extra password.'],
  ['Which ads are accepted?', 'Businesses, startups, websites, apps, projects, events and posters. Every ad is reviewed by our team: misleading, illegal or shocking content is refused.'],
  ['Where is my ad displayed?', 'According to the options you choose: in Afrolook, on our partner sites and apps, or through share per visit, as soon as it is approved.'],
  ['How long does my ad stay online?', 'There is no duration to choose: your ad runs until its budget is spent. You can stop and restart it at any time, unless our team blocks it.'],
];
export const adsFaqLdEn = { '@context': 'https://schema.org', '@type': 'FAQPage', mainEntity: FAQ_EN.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) };

export function adsLandingEn(api) {
  return `${adsSubnavEn('ads')}<section class="adfeat" id="adfeat" hidden aria-label="Ads of the moment"><div class="wrap"><b class="adfeat-t">Featured</b><div class="adfeat-row" id="adfeat-row"></div><a class="adfeat-all" href="#annonces">All ads →</a></div></section>
<section class="adh"><div class="wrap adh-grid">
 <div class="adh-l">
  <span class="adh-kick">${ico('rocket', 16)} WhatsApp · Telegram · Facebook campaign</span>
  <h1>Get your ad shared on <em>WhatsApp, Telegram, Facebook…</em> by sharers all across Africa.</h1>
  <p class="lead">You choose the audience to reach. It is <b>measured by real openings of your link</b>, protected by an anti-fraud system, and the campaign never exceeds your budget. Business, website, app, event: bring in real visits.</p>
  <div class="cta"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Launch a campaign</a><a class="btn btn-line adbig" href="#simulateur">Simulate my audience</a></div>
  <ul class="adh-pts"><li>${ico('check', 18)} Measured audience</li><li>${ico('check', 18)} Valid visits only</li><li>${ico('check', 18)} Anti-fraud</li><li>${ico('check', 18)} Live tracking</li></ul>
  <a class="adshare" href="#annonces-gratuites"><b>No budget?</b><span>Post a free ad, shown on Afrolook, SlashAtlas, Pronoflash and Épargne+ (1 ad, 5 days, not renewable).</span><i>See the free offer →</i></a>
 </div>
 <div class="adh-r"><div class="adh-glow"></div><div class="chm-hero">${waPhone('en')}</div>
  <div class="adh-chip c1">${ico('check', 16)} Valid visit</div><div class="adh-chip c2">${ico('shield', 16)} Anti-fraud</div><div class="adh-chip c3">Shared on WhatsApp</div></div>
</div></section>

${simulatorSection('en', api, ico, G)}
${channelMocks('en', ico, phone('Your ad in the Afrolook feed'))}
${stepsSection('en')}
${trustSection('en', ico)}
${networkSection('en', ico)}
<section class="adpubbar"><div class="wrap"><div><b>Do you own a website or an app?</b><span>Become a publisher: show ads on it, see your real audience over 60 days and choose the ad categories you accept. No site? Share ads through Afrolook jobs and get paid per valid visit.</span></div><a class="btn btn-primary adsm" href="/ads/diffuseur/">Become a publisher</a><a class="adlinkbtn" href="/ads/diffuseur/documentation/">Integration guide</a></div></section>

<section class="adstats"><div class="wrap"><div class="adst-row">
 ${stat(`<span data-aud>${AUDIENCE_EN}</span>`, 'people in the audience', 'across our platforms and our partners\' platforms')}
 ${stat('0 FCFA', 'to advertise', '1 free ad of 5 days, not renewable')}
 ${stat('4', 'platforms', 'one ad, shown everywhere')}
</div></div></section>

<section class="adsec" id="annonces-gratuites"><div class="wrap"><span class="kicker">Launch offer · 100% free ads</span><h2 class="h2">No budget? Post a free ad on our platforms.</h2>
<p class="sub">With your Google account: 1 free ad of 5 days (not renewable), approved by our team, shown automatically on Afrolook, SlashAtlas, Pronoflash and Épargne+, to <span data-aud>${AUDIENCE_EN}</span> people.</p>
<div class="cta" style="margin:0 0 22px"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Post my free ad</a></div>
<div class="adp3">
 <article class="adp"><div class="adp-top"><img src="/img/logo.webp" width="46" height="46" alt=""><div><h3>Afrolook</h3><small>The social network of African creators</small></div></div><p>Your ad appears in the feed, between creators' posts. An action button leads to your site, app or WhatsApp.</p></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/slashatlas.webp" width="46" height="46" alt=""><div><h3>SlashAtlas.com</h3><small>Posters and creations on order</small></div></div><p>An audience of creators and customers who order posters, visuals and video edits.</p></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/pronoflash.webp" width="46" height="46" alt=""><div><h3>Pronoflash</h3><small>Predictions and sports news</small></div></div><p>A passionate sports audience, very active on match days.</p></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/epargneplus.webp" width="46" height="46" alt=""><div><h3>Épargne+</h3><small>Savings in FCFA</small></div></div><p>An audience that saves and manages money from their phone, attentive to useful offers.</p></article>
</div></div></section>

<section class="adsec soft"><div class="wrap"><span class="kicker">What can you promote?</span><h2 class="h2">Anything worth being seen.</h2>
<div class="adt4">
 <article class="adt">${ico('bag', 30)}<h3>A business or a startup</h3><p>Your activity, your offer, your brand.</p></article>
 <article class="adt">${ico('globe', 30)}<h3>A website</h3><p>Shop, blog, portfolio, service: bring visitors.</p></article>
 <article class="adt">${ico('phone', 30)}<h3>An app</h3><p>Android or iPhone: a Download button takes people straight to the store.</p></article>
 <article class="adt">${ico('rocket', 30)}<h3>A project</h3><p>Association, event, fundraising: make it known.</p></article>
 <article class="adt">${ico('poster', 30)}<h3>A poster</h3><p>Concert, training, promotion: your visual, big.</p></article>
</div></div></section>

<section class="adsec"><div class="wrap"><span class="kicker">Free ad · how it works</span><h2 class="h2">Four steps, a few minutes.</h2>
<div class="ads4">
 <article class="ads"><i>1</i><h3>Sign in with Google</h3><p>One click, no extra password. You enter your brand name and logo once.</p></article>
 <article class="ads"><i>2</i><h3>Create your ad</h3><p>Choose what you promote, add your image or video, your title and your button. Or pick a Share campaign.</p></article>
 <article class="ads"><i>3</i><h3>Our team approves it</h3><p>Every ad is reviewed before it goes live, to keep the platforms trustworthy.</p></article>
 <article class="ads"><i>4</i><h3>It is shown everywhere</h3><p>On Afrolook, SlashAtlas, Pronoflash and Épargne+. You follow the results in your space.</p></article>
</div>
<div class="cta" style="margin-top:34px"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Start now, it is free</a></div></div></section>

<section class="adsec" id="annonces"><div class="wrap"><span class="kicker">Live ads</span><h2 class="h2">What advertisers are already posting.</h2>
<p class="sub">Every ad was approved by our team before appearing here.</p>
<div class="adg" id="adgallery" data-api="${api}/ads/api/web/public"></div>
<p class="adempty" id="adempty" hidden>The first ads are coming. <a href="/ads/espace/">Be the first to advertise.</a></p>
<noscript><p class="adempty">Enable JavaScript to see the live ads.</p></noscript></div></section>

<section class="adsec soft"><div class="wrap"><span class="kicker">Frequently asked questions</span><h2 class="h2">You are wondering…</h2>
<div class="faq">${FAQ_EN.map(([q, a], i) => `<details${i === 0 ? ' open' : ''}><summary>${q}</summary><p>${a}</p></details>`).join('')}</div></div></section>

<section class="adfinal"><div class="wrap"><h2>Ready to launch your WhatsApp, Telegram and Facebook campaign?</h2><p>Simulate your audience, top up your balance, follow your visits live. Or start with a free ad. The advertiser space is currently in French.</p>
 <div class="cta" style="justify-content:center"><a class="btn adbig adwhite" href="/ads/espace/">${G} Launch a campaign</a><a class="btn adbig adghost" href="#simulateur">Simulate my audience</a></div></div></section>
<script src="/js/ads.js?v=__ASSET_V__" type="module"></script>`;
}

// ───────── page /ads/partager/ : kit de partage (liens, messages prêts, affiches) ─────────
export const KIT_META = { title: 'Kit de partage | Afrolook Ads', desc: 'Les liens, les messages et les affiches d\'Afrolook Ads à partager dans les groupes WhatsApp, Telegram et Facebook.' };
const KIT_LINKS = [
  ['Annonceurs : annonces Afrolook Ads', 'https://afrolookmedia.com/ads/', '📢 Fais connaître ton entreprise sur Afrolook et chez nos partenaires : tu choisis ton budget, l\'annonce est validée par notre équipe puis diffusée, et tu suis tes vues en direct avec ton compte Google.'],
  ['Annonceurs : Campagne Partage', 'https://afrolookmedia.com/ads/#partage', '💼 Tu as une activité ? Fais partager ton annonce sur WhatsApp, Telegram et Facebook par de vraies personnes : tu paies l\'audience que tu veux atteindre, seules les visites valides sont comptés.'],
  ['Partageurs : jobs et tâches Afrolook', 'https://afrolookmedia.com/gagner/#jobs', '💰 Gagne de l\'argent en partageant des annonces avec les jobs Afrolook : environ 5 F par visite valide. Crée ton profil, partage, et retire tes gains en argent réel.'],
  ['Diffuseurs : sites et applications', 'https://afrolookmedia.com/ads/diffuseur/', '🌐 Tu as un site ou une application ? Affiche les annonces Afrolook Ads chez toi, vois ton audience réelle et choisis les catégories d\'annonces que tu acceptes.'],
  ['English : Advertise', 'https://afrolookmedia.com/en/ads/', '📢 Advertise your business on Afrolook and with our partners, or have people share your ad on WhatsApp, Telegram and Facebook.'],
];
const KIT_POSTERS = [
  ['Affiche : Campagne Partage (annonceurs)', '/img/ads/affiche-annonceurs.png', 'affiche-afrolook-ads-campagne-partage.png', 'https://afrolookmedia.com/ads/#partage', '💼 Fais partager ton annonce par de vraies personnes sur WhatsApp, Telegram, Facebook et TikTok. Tu paies l\'audience, seules les visites valides sont comptés.'],
  ['Affiche : Jobs et tâches Afrolook (partageurs)', '/img/ads/affiche-jobs.png', 'affiche-afrolook-jobs.png', 'https://afrolookmedia.com/gagner/#jobs', '💰 Gagne de l\'argent en partageant des annonces : environ 5 F par visite valide, jusqu\'à 10 000 F par jour (montants indicatifs). Crée ton profil et commence.'],
];
const attr = (s) => String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
const shareRow = (url, msg) => `<div class="kit-act"><button class="btn btn-primary adsm" type="button" data-copy="${attr(url)}">Copier le lien</button><button class="btn btn-line adsm" type="button" data-copy="${attr(msg + '\n' + url)}">Copier le message</button><a class="btn btn-line adsm" target="_blank" rel="noopener" data-wa="${attr(msg + '\n' + url)}" href="#">WhatsApp</a><a class="btn btn-line adsm" target="_blank" rel="noopener" data-tg-url="${attr(url)}" data-tg-text="${attr(msg)}" href="#">Telegram</a><a class="btn btn-line adsm" target="_blank" rel="noopener" data-fb="${attr(url)}" href="#">Facebook</a></div>`;
export function adsKitPage() {
  return `${adsSubnav('')}<section class="adsec"><div class="wrap"><span class="kicker">Afrolook Ads</span><h1 class="h2">Kit de partage</h1>
<p class="sub">Les liens, les messages prêts à coller et les affiches à publier dans les groupes WhatsApp, Telegram et Facebook. Les aperçus de lien affichent déjà l'affiche d'Afrolook Ads.</p>
<h2 class="h2" style="font-size:clamp(22px,2.6vw,30px);margin-top:30px">Liens à partager</h2>
<div class="kit-list">${KIT_LINKS.map(([t, u, m]) => `<article class="kit-card"><h3>${t}</h3><input class="kit-url" readonly value="${attr(u)}" aria-label="Lien"><p class="kit-msg">${m}</p>${shareRow(u, m)}</article>`).join('')}</div>
<h2 class="h2" style="font-size:clamp(22px,2.6vw,30px);margin-top:38px">Affiches</h2>
<div class="kit-posters">${KIT_POSTERS.map(([t, img, file, u, m]) => `<article class="kit-card kit-poster"><h3>${t}</h3><img src="${img}" width="1080" height="1350" alt="${attr(t)}" loading="lazy"><p class="kit-msg">${m}</p><div class="kit-act"><a class="btn btn-primary adsm" href="${img}" download="${file}">Télécharger l'affiche</a><button class="btn btn-line adsm" type="button" data-copy="${attr(m + '\n' + u)}">Copier le message</button></div></article>`).join('')}</div>
<p class="adnote">Les montants des affiches sont indicatifs. Publie l'affiche avec le message et le lien : les personnes qui cliquent arrivent directement sur la bonne page.</p></div></section>
<script>(function(){var q=function(s,r){return Array.prototype.slice.call((r||document).querySelectorAll(s))};
q('[data-wa]').forEach(function(a){a.href='https://wa.me/?text='+encodeURIComponent(a.dataset.wa)});
q('[data-tg-url]').forEach(function(a){a.href='https://t.me/share/url?url='+encodeURIComponent(a.dataset.tgUrl)+'&text='+encodeURIComponent(a.dataset.tgText)});
q('[data-fb]').forEach(function(a){a.href='https://www.facebook.com/sharer/sharer.php?u='+encodeURIComponent(a.dataset.fb)});
q('.kit-url').forEach(function(i){i.addEventListener('focus',function(){i.select()})});
q('[data-copy]').forEach(function(b){var t=b.textContent;b.addEventListener('click',function(){var v=b.dataset.copy,done=function(){b.textContent='Copié ✓';setTimeout(function(){b.textContent=t},1600)};
if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(v).then(done,function(){fb(v);done()})}else{fb(v);done()}});});
function fb(v){var e=document.createElement('textarea');e.value=v;e.style.position='fixed';e.style.opacity='0';document.body.appendChild(e);e.select();try{document.execCommand('copy')}catch(x){}document.body.removeChild(e)}})();</script>`;
}

export function adsLanding(api) {
  return `${adsSubnav('ads')}<section class="adfeat" id="adfeat" hidden aria-label="Annonces à la une"><div class="wrap"><b class="adfeat-t">À la une</b><div class="adfeat-row" id="adfeat-row"></div><a class="adfeat-all" href="#annonces">Toutes les annonces →</a></div></section>
<section class="adh"><div class="wrap adh-grid">
 <div class="adh-l">
  <span class="adh-kick">${ico('rocket', 16)} Campagne WhatsApp · Telegram · Facebook</span>
  <h1>Fais partager ton annonce sur <em>WhatsApp, Telegram, Facebook…</em> par des partageurs partout en Afrique.</h1>
  <p class="lead">Tu choisis l'audience à atteindre. Elle est <b>mesurée par de vraies ouvertures de ton lien</b>, protégée par un système anti-fraude, et la campagne ne dépasse jamais ton budget. Entreprise, site, application, événement : amène de vraies visites.</p>
  <div class="cta"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Lancer une campagne</a><a class="btn btn-line adbig" href="#simulateur">Simuler mon audience</a></div>
  <ul class="adh-pts"><li>${ico('check', 18)} Audience mesurée</li><li>${ico('check', 18)} Visites valides seulement</li><li>${ico('check', 18)} Anti-fraude</li><li>${ico('check', 18)} Suivi en direct</li></ul>
  <a class="adshare" href="#annonces-gratuites"><b>Pas de budget ?</b><span>Publie une annonce gratuite, diffusée sur Afrolook, SlashAtlas, Pronoflash et Épargne+ (1 annonce, 5 jours, non renouvelable).</span><i>Voir l'offre gratuite →</i></a>
 </div>
 <div class="adh-r"><div class="adh-glow"></div><div class="chm-hero">${waPhone('fr')}</div>
  <div class="adh-chip c1">${ico('check', 16)} Visite valide</div><div class="adh-chip c2">${ico('shield', 16)} Anti-fraude</div><div class="adh-chip c3">Partagé sur WhatsApp</div></div>
</div></section>

${simulatorSection('fr', api, ico, G)}
${channelMocks('fr', ico, phone('Ton annonce dans le fil Afrolook'))}
${stepsSection('fr')}
${trustSection('fr', ico)}
${networkSection('fr', ico)}
<section class="adpubbar"><div class="wrap"><div><b>Tu as un site ou une application ?</b><span>Deviens diffuseur : affiche les annonces chez toi, vois ton audience réelle sur 60 jours, choisis les catégories d'annonces que tu acceptes.</span></div><a class="btn btn-primary adsm" href="/ads/diffuseur/">Devenir diffuseur</a><a class="adlinkbtn" href="/ads/diffuseur/documentation/">Documentation d'intégration</a></div></section>

<section class="adstats"><div class="wrap"><div class="adst-row">
 ${stat(`<span data-aud>${AUDIENCE}</span>`, 'personnes d\'audience', 'sur nos plateformes et celles de nos partenaires')}
 ${stat('0 FCFA', 'pour annoncer', '1 annonce gratuite de 5 jours, non renouvelable')}
 ${stat('4', 'plateformes', 'une seule annonce, diffusée partout')}
</div></div></section>

<section class="adsec adwallsec"><div class="wrap"><span class="kicker">Nos partenaires</span><h2 class="h2">Ils font confiance à Afrolook Ads.</h2>
<p class="sub">Nos plateformes, et les marques qui annoncent chez nous.</p>
<div class="adwall" id="adpartners">${PARTNERS.map((p) => `<div class="adpart" title="${p.n}">${p.img ? `<img src="${p.img}" alt="${p.n}" width="56" height="56" loading="lazy">` : `<i class="adp-logo plus">${p.mark}</i>`}<span>${p.n}</span></div>`).join('')}<span id="adpartners-dyn" data-api="${api}/ads/api/partners" data-audience="${api}/ads/api/audience" style="display:contents"></span></div></div></section>

<section class="adsec" id="annonces-gratuites"><div class="wrap"><span class="kicker">Offre de lancement · annonces 100 % gratuites</span><h2 class="h2">Pas de budget ? Publie une annonce gratuite sur nos plateformes.</h2>
<p class="sub">Avec ton compte Google : 1 annonce gratuite de 5 jours (non renouvelable), validée par notre équipe, diffusée automatiquement sur Afrolook, SlashAtlas, Pronoflash et Épargne+, auprès de <span data-aud>${AUDIENCE}</span> de personnes.</p>
<div class="cta" style="margin:0 0 22px"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Publier mon annonce gratuite</a></div>
<div class="adp3">
 <article class="adp"><div class="adp-top"><img src="/img/logo.webp" width="46" height="46" alt=""><div><h3>Afrolook</h3><small>Réseau social des créateurs africains</small></div></div><p>Ton annonce apparaît dans le fil, entre les publications des créateurs. Un bouton d'action mène vers ton site ou ton application.</p><span class="adp-tag">Dans l'application et sur le web</span></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/slashatlas.webp" width="46" height="46" alt=""><div><h3>SlashAtlas.com</h3><small>Affiches et créations par commande</small></div></div><p>Une audience de créateurs et de clients qui commandent des affiches, des visuels et des montages.</p><span class="adp-tag">Sur le site et l'application mobile</span></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/pronoflash.webp" width="46" height="46" alt=""><div><h3>Pronoflash</h3><small>Pronostics et actualité sportive</small></div></div><p>Une audience passionnée de sport, très active les jours de match.</p><span class="adp-tag">Sur le site et l'application</span></article>
 <article class="adp"><div class="adp-top"><img src="/img/partners/epargneplus.webp" width="46" height="46" alt=""><div><h3>Épargne+</h3><small>Épargne en FCFA</small></div></div><p>Une audience qui épargne et gère son argent depuis son téléphone, attentive aux offres utiles.</p><span class="adp-tag">Dans l'application</span></article>
 <article class="adp more"><div class="adp-top"><i class="adp-logo plus">+</i><div><h3>D'autres plateformes</h3><small>Le réseau s'agrandit</small></div></div><p>De nouveaux partenaires rejoignent la régie : ton annonce y sera diffusée aussi, sans rien changer de ton côté.</p><span class="adp-tag">Bientôt</span></article>
</div></div></section>

<section class="adsec soft" id="types"><div class="wrap"><span class="kicker">Que peux-tu annoncer ?</span><h2 class="h2">Sept types d'annonce, un bouton clair pour chacun.</h2>
<p class="sub">Le type choisit le bouton : il ne se change pas, pour que le visiteur sache toujours où il va. Tu fournis un lien ou un numéro, et nous vérifions la destination.</p>
<div class="adt4 adt7">
 <article class="adt">${ico('bag', 30)}<h3>Produit</h3><p>Un article précis, avec son prix affiché. Tu fournis le lien de la page du produit et son prix.</p><span class="adbtnchip">Acheter</span></article>
 <article class="adt">${ico('globe', 30)}<h3>Boutique ou site</h3><p>Ta boutique, ton blog, ton portfolio, ton service : amène des visiteurs.</p><span class="adbtnchip">Visiter le site</span></article>
 <article class="adt">${ico('phone', 30)}<h3>Application</h3><p>Android ou iPhone. Tu fournis le lien Google Play ou App Store.</p><span class="adbtnchip">Installer</span></article>
 <article class="adt">${ico('chat', 30)}<h3>WhatsApp</h3><p>Une discussion qui s'ouvre en un geste avec ton numéro WhatsApp.</p><span class="adbtnchip">Écrire sur WhatsApp</span></article>
 <article class="adt">${ico('call', 30)}<h3>Appel</h3><p>Le visiteur t'appelle directement, depuis son téléphone.</p><span class="adbtnchip">Appeler</span></article>
 <article class="adt">${ico('share', 30)}<h3>Page de réseau social</h3><p>Ta page Facebook, Instagram, TikTok, YouTube ou Telegram.</p><span class="adbtnchip">Suivre la page</span></article>
 <article class="adt">${ico('calendar', 30)}<h3>Événement</h3><p>Concert, formation, soirée, inscription : une page où l'on réserve.</p><span class="adbtnchip">Réserver</span></article>
</div></div></section>

<section class="adsec"><div class="wrap"><span class="kicker">Annonce gratuite · comment ça marche</span><h2 class="h2">Quatre étapes, quelques minutes.</h2>
<div class="ads4">
 <article class="ads"><i>1</i><h3>Connecte-toi avec Google</h3><p>Un seul clic, pas de mot de passe de plus. Tu renseignes ensuite ta marque et ton logo, une seule fois.</p></article>
 <article class="ads"><i>2</i><h3>Crée ton annonce</h3><p>Choisis le type d'annonce, ajoute ton image ou ta vidéo et ton texte, puis ta destination (lien ou numéro). Le bouton est choisi par le type.</p></article>
 <article class="ads"><i>3</i><h3>Notre équipe la valide</h3><p>Chaque annonce est relue avant d'être publiée, pour garder une audience de confiance. Tu reçois un e-mail dès qu'elle est validée.</p></article>
 <article class="ads"><i>4</i><h3>Elle est diffusée</h3><p>Gratuitement sur Afrolook, SlashAtlas, Pronoflash et Épargne+, ou avec les options payantes de ton choix. Tu suis tes vues et tes visites, et tu reçois un e-mail à chaque palier de 100 vues.</p></article>
</div>
<div class="cta" style="margin-top:34px"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Commencer maintenant, c'est gratuit</a></div></div></section>

<section class="adsec" id="diffuser"><div class="wrap"><span class="kicker">Comment diffuser ?</span><h2 class="h2">Trois façons de diffuser, que tu peux cumuler.</h2>
<p class="sub">Un seul solde annonceur, une enveloppe par option. Une fois l'annonce validée, il n'y a plus de remboursement : tu l'arrêtes et la relances quand tu veux. Refusée, annulée avant validation ou arrêtée par notre équipe, le budget non dépensé te revient.</p>
<div class="adp3">
 <article class="adp"><div class="adp-top"><i class="adp-logo plus">1</i><div><h3>Gratuit sur nos plateformes</h3><small>Une seule annonce, 5 jours</small></div></div><p>Ton annonce est diffusée sur Afrolook, SlashAtlas, Pronoflash et Épargne+. Elle n'est pas renouvelable et devient payante dès que tu actives une option.</p><span class="adp-tag">Sans budget</span></article>
 <article class="adp"><div class="adp-top"><i class="adp-logo plus">2</i><div><h3>Dans Afrolook et chez les partenaires</h3><small>Au prix pour 1 000 vues</small></div></div><p>Tu fixes un budget par option : dans Afrolook, et chez les sites et applications partenaires (bannière, carte, vidéo, plein écran…). Chaque vue valide est comptée par nos serveurs, au prix de son format.</p><span class="adp-tag">Budget au choix</span></article>
 <article class="adp"><div class="adp-top"><i class="adp-logo plus">3</i><div><h3>Partage à la visite</h3><small>500 F pour 1 000 personnes</small></div></div><p>Des personnes partagent ton annonce sur WhatsApp, Telegram et Facebook et gagnent à chaque visite valide. Le lien ouvre une page avec le bouton de ton annonce. Tu paies l'audience à atteindre.</p><span class="adp-tag">Audience à atteindre</span></article>
</div>
<div class="tablewrap" style="margin-top:26px"><table class="doc-table"><thead><tr><th>Format</th><th>Prix pour 1 000 vues valides</th></tr></thead><tbody>
 <tr><td>Bannière</td><td>1 000 F</td></tr><tr><td>Bandeau collant</td><td>1 250 F</td></tr><tr><td>Carte native</td><td>1 500 F</td></tr><tr><td>Carrousel</td><td>1 800 F</td></tr><tr><td>Affiche</td><td>2 000 F</td></tr><tr><td>Vidéo dans le fil</td><td>2 500 F</td></tr><tr><td>Plein écran (interstitiel)</td><td>3 000 F</td></tr><tr><td>Récompensée (vidéo regardée en entier)</td><td>3 500 F</td></tr>
</tbody></table></div>
<p class="adnote">Les vues sont toujours <b>mesurées</b> par nos serveurs : une vue compte quand l'annonce est restée visible assez longtemps, jamais sur la seule parole du site qui l'affiche. Pour le partage, l'audience annoncée est une <b>estimation</b> à partir des visites valides ; jamais une audience garantie.</p></div></section>

<section class="adsec soft" id="securite"><div class="wrap"><span class="kicker">Sécurité et confiance</span><h2 class="h2">Pas de fraude, pas de piège pour le visiteur.</h2>
<div class="adt4">
 <article class="adt">${ico('shield', 30)}<h3>Destination vérifiée</h3><p>Lien en https obligatoire, pas de lien raccourci qui cache la vraie destination, pas de téléchargement direct. Une application mène à Google Play ou à l'App Store.</p></article>
 <article class="adt">${ico('eye', 30)}<h3>Revérifiée chaque jour</h3><p>Si le lien d'une annonce en ligne change et devient interdit, l'annonce est mise en pause tout de suite et notre équipe est prévenue.</p></article>
 <article class="adt">${ico('click', 30)}<h3>Vues et visites mesurés</h3><p>Jetons signés, plafonds par appareil, détection des robots : ce qui n'est pas valide n'est ni facturé, ni payé.</p></article>
 <article class="adt">${ico('check', 30)}<h3>Aucun faux chiffre</h3><p>Une annonce n'affiche jamais de faux j'aime, commentaires ou vues. Chaque visiteur peut la signaler en un geste.</p></article>
</div></div></section>

${formatsSection()}

<section class="adsec" id="annonces"><div class="wrap"><span class="kicker">Annonces en ligne</span><h2 class="h2">Ce que les annonceurs publient déjà.</h2>
<p class="sub">Chaque annonce a été validée par notre équipe avant d'apparaître ici.</p>
<div class="adg" id="adgallery" data-api="${api}/ads/api/web/public"></div>
<p class="adempty" id="adempty" hidden>Les premières annonces arrivent. <a href="/ads/espace/">Sois le premier à annoncer.</a></p>
<noscript><p class="adempty">Active JavaScript pour voir les annonces en ligne.</p></noscript></div></section>

<section class="adsec soft"><div class="wrap adtwo">
 <div><span class="kicker">Ton espace annonceur</span><h2 class="h2">Suis tes annonces en direct.</h2>
 <p class="sub">Vues, visites, statut de validation, jours restants : tout se gère dans ton espace, avec ton compte Google.</p>
 <ul class="adlist"><li>${ico('check', 18)} Crée ou arrête une annonce quand tu veux</li><li>${ico('check', 18)} Vois le nombre de vues et de visites, jour après jour</li><li>${ico('check', 18)} Reçois un e-mail à la validation, puis à chaque palier de 100 vues</li><li>${ico('check', 18)} Annonce gratuite : une seule, 5 jours, non renouvelable</li></ul>
 <div class="cta"><a class="btn btn-primary adbig" href="/ads/espace/">${G} Ouvrir mon espace</a></div></div>
 <div class="addash"><div class="addash-h"><b>Mes annonces <small class="adcount">Aperçu</small></b><span class="btn btn-primary adsm">+ Nouvelle annonce</span></div>
  <div class="addash-r"><div><b>Kofi Studio</b><small>Visiter le site · 5 jours</small></div><span class="st ok">En ligne</span><span class="n">${ico('eye', 14)} 2 480</span><span class="n">${ico('click', 14)} 186</span></div>
  <div class="addash-r"><div><b>Festival Afro Beats</b><small>En savoir plus · 5 jours</small></div><span class="st wait">En validation</span><span class="n">—</span><span class="n">—</span></div>
  <div class="addash-r"><div><b>App Taxi Lomé</b><small>Télécharger · 5 jours</small></div><span class="st end">Terminée</span><span class="n">${ico('eye', 14)} 1 946</span><span class="n">${ico('click', 14)} 158</span></div>
 </div></div></section>

<section class="adsec"><div class="wrap adcontact">
 <div class="adcontact-l"><span class="kicker">Pour les diffuseurs : sites et applications</span><h2 class="h2">Affiche nos annonces chez toi.</h2>
 <p class="sub">Tu as un site ou une application en ligne ? Crée ton profil de diffuseur et ajoute-les : après validation par notre équipe, chacun reçoit son identifiant publicitaire. Une question ? Écris-nous.</p></div>
 <div class="adcontact-r"><a class="btn btn-primary adbig" href="/ads/diffuseur/">Devenir diffuseur</a><a class="adlinkbtn" href="/ads/diffuseur/documentation/">Documentation d'intégration</a><a class="adlinkbtn" href="/contact/">${ico('mail', 18)} Nous contacter</a></div>
</div></section>

<section class="adsec soft"><div class="wrap"><span class="kicker">Questions fréquentes</span><h2 class="h2">Tu te demandes…</h2>
<div class="faq">${FAQ.map(([q, a], i) => `<details${i === 0 ? ' open' : ''}><summary>${q}</summary><p>${a}</p></details>`).join('')}</div></div></section>

<section class="adfinal"><div class="wrap"><h2>Prêt à lancer ta campagne WhatsApp, Telegram et Facebook ?</h2><p>Simule ton audience, recharge ton solde, suis tes visites en direct. Ou commence par une annonce gratuite.</p>
 <div class="cta" style="justify-content:center"><a class="btn adbig adwhite" href="/ads/espace/">${G} Lancer une campagne</a><a class="btn adbig adghost" href="#simulateur">Simuler mon audience</a></div></div></section>
<dialog class="addlg" id="addetail" aria-label="Détail de l'annonce"><div class="addlg-in"><button class="addlg-x" type="button" id="addetail-x" aria-label="Fermer">×</button><div id="addetail-body"></div></div></dialog>
<script src="/js/ads.js?v=__ASSET_V__" type="module"></script>`;
}

// ───────── espace annonceur (page dynamique : connexion Google, création, suivi) ─────────
export function adsSpace(fbConfig, api) {
  const adTypes = [['product', 'bag', 'Produit', 'Acheter'], ['site', 'globe', 'Boutique ou site', 'Visiter le site'], ['app', 'phone', 'Application', 'Installer'], ['whatsapp', 'chat', 'WhatsApp', 'Écrire sur WhatsApp'],
    ['call', 'call', 'Appel', 'Appeler'], ['social', 'share', 'Page de réseau social', 'Suivre la page'], ['event', 'calendar', 'Événement', 'Réserver']];
  const countries = [['ALL', 'Tous les pays'], ['AFRICA', 'Toute l\'Afrique'], ['TG', 'Togo'], ['CI', 'Côte d\'Ivoire'], ['BJ', 'Bénin'], ['SN', 'Sénégal'], ['CM', 'Cameroun'], ['BF', 'Burkina Faso'], ['ML', 'Mali'], ['GN', 'Guinée'], ['GA', 'Gabon'], ['CD', 'RD Congo'], ['FR', 'France']];
  const COUNTRIES = countries.filter(([c]) => c !== 'ALL' && c !== 'AFRICA');
  return `<link rel="modulepreload" href="https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js"><link rel="modulepreload" href="https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js">${adsSubnav('espace')}<section class="adsp"><div class="wrap" id="adspace" data-api="${api}">
 <script type="application/json" id="fbcfg" data-space="${api}/ads/api/space">${JSON.stringify(fbConfig)}</script>
 <div class="adsp-top"><div><span class="kicker">Afrolook Ads</span><h1 class="h2" style="margin-top:6px">Mon espace annonceur</h1></div>
  <div class="adsp-user" id="adsp-user" hidden><i class="admk-av" id="u-av">K</i><span><b id="u-name"></b><small id="u-mail"></small></span><button class="adlinkbtn" id="signout" type="button">Déconnexion</button></div></div>
 <p class="adstatus" id="adstatus" role="status" aria-live="polite" hidden></p>
 ${supportLine("Bonjour, j'ai besoin d'aide dans mon espace annonceur Afrolook Ads.")}

 <div class="adgate" id="adgate"><div class="adgate-c">${ico('shield', 34)}<h2>Connecte-toi pour annoncer</h2>
  <p>Ton compte Google suffit : pas de mot de passe de plus. Tu renseignes ensuite ta marque et ton logo, une seule fois. Nous n'utilisons que ton nom et ton adresse e-mail pour te prévenir quand ton annonce est validée.</p>
  <button class="btn btn-primary adbig" id="signin" type="button">${G} Continuer avec Google</button><small>Tu choisis ton budget et tu le paies depuis ton solde annonceur, rechargé par Mobile Money, ou par carte bancaire depuis l’application.</small></div></div>

 <div id="adapp" hidden>
  <div class="profban" id="profban" role="status" hidden></div>
  <div class="adkpis" id="advkpis" aria-live="polite"><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div></div>
  <div class="adtabs"><a class="on" href="#tab-creer" data-tab="creer">Créer une annonce</a><a href="#tab-mes" data-tab="mes">Mes annonces <i id="mycount">0</i></a><a href="#tab-solde" data-tab="solde">Mon solde</a><a href="#tab-profil" data-tab="profil">Mon profil de marque <i id="profbadge">!</i></a></div>

  <div id="tab-creer"><div class="adform-g">
   <form class="adform" id="adform" novalidate>
     <div class="adsteps" id="f-steps" aria-hidden="true"><span class="on"><i>1</i> Quoi</span><span><i>2</i> Ton annonce</span><span><i>3</i> Destination</span><span><i>4</i> Diffusion</span></div>
     <div class="adfs adstep" data-step="1"><h3><i>1</i> Que veux-tu annoncer ?</h3>
      <p class="adnote" style="margin-top:-6px">Le type choisit le bouton de ton annonce : il ne se change pas, pour que le visiteur sache toujours où il va.</p>
      <div class="adtype adtype7" id="f-type">${adTypes.map(([k, i, l, b], n) => `<label class="${n === 1 ? 'on' : ''}" data-v="${k}">${ico(i, 26)}<b>${l}</b><small>Bouton « ${b} »</small></label>`).join('')}</div></div>
    <div class="adfs adstep" data-step="2" hidden><h3><i>2</i> Ton annonce</h3>
     <label class="fl" for="f-title">Titre <small>(60 caractères)</small><input id="f-title" maxlength="60" autocomplete="off" placeholder="Nom de ton entreprise, de ton site, de ton projet…"></label>
     <label class="fl" for="f-text">Texte <small>(220 caractères)</small><textarea id="f-text" rows="3" maxlength="220" placeholder="Explique en une ou deux phrases ce que tu proposes."></textarea></label>
     <p class="adnote" style="margin-top:-4px">Où s’affichent ton titre et ton texte : dans les annonces de type carte ou native, sur nos plateformes, et — pour une <b>Campagne Partage</b> — dans le message que les partageurs publient avec ton lien (WhatsApp, Telegram, Facebook…) et dans l’aperçu du lien. Les <b>bannières prêtes</b> (320×50, 300×250…) n’affichent que ton image.</p>
     <label class="fl" for="f-cat">Catégorie de l'annonce <small>(obligatoire)</small><select id="f-cat"><option value="">Choisir…</option>${catOptions()}</select></label>
     <p class="adnote" id="f-cat-note" hidden>Catégorie sensible : ton annonce n'est diffusée que chez les diffuseurs qui l'acceptent explicitement, et jamais dans la galerie publique. Le contenu sexuellement explicite est interdit.</p>
     <div class="fl"><span>Image ou vidéo</span>
      <label class="adup" for="f-file"><div class="adup-i">${ico('poster', 30)}</div><div><b id="f-file-name">Choisis une image ou une vidéo</b><small>Images JPG, PNG ou GIF animé (jusqu'à 5) <b>et</b> une vidéo MP4 de <b>50 secondes maximum</b> (100 Mo), ensemble ou séparément : chaque choix s'ajoute. Tu peux aussi cliquer sur l'image d'un aperçu pour la remplacer.</small></div></label>
      <div class="adkinds" role="group" aria-label="Ajouter un visuel (les trois peuvent se combiner)">
       <button type="button" data-acc="image/jpeg,image/png,image/webp" data-multi="1"><b>Image</b><small>1 image, ou 2 à 5 pour un carrousel</small></button>
       <button type="button" data-acc="image/gif" data-multi="1"><b>GIF animé</b><small>petite vidéo muette, 4 Mo au plus</small></button>
       <button type="button" data-acc="video/mp4,video/quicktime"><b>Vidéo</b><small>MP4, 50 secondes au plus</small></button>
      </div>
      <div class="imgtips coverbox" id="f-cover-box" hidden><b>Image d'aperçu de la vidéo</b><small>Les gens la voient avant de lancer la vidéo. Nous en prenons une dans ta vidéo ; tu peux mettre la tienne.</small>
       <div class="coverrow"><img id="f-cover-img" alt="Image d'aperçu de la vidéo" hidden><div><label class="adlinkbtn" for="f-cover">Choisir une autre image</label><button type="button" class="adlinkbtn" id="f-cover-auto" hidden>Reprendre celle de la vidéo</button></div></div>
       <input id="f-cover" type="file" accept="image/jpeg,image/png,image/webp" hidden></div>
      <div class="imgtips" data-adsonly><b>Image idéale : carrée, 1080 × 1080 px</b><small>Sujet et texte au centre, gros et lisibles. Ton image s'affiche toujours entière : dans une petite bannière (carré), un rectangle (paysage) ou une carte (portrait), le reste se remplit d'un fond flouté. Évite les images très allongées et le texte minuscule.</small><b id="f-file-tip" class="imgtip" hidden></b>
      <div class="imgex" aria-hidden="true">
        <figure><div class="ex ex-ok"><b>-30 %</b><span>Boutique Kofi</span><u>Commande</u></div><figcaption><i class="y">✓</i> Bon : carré, texte gros au centre</figcaption></figure>
        <figure><div class="ex ex-no"><span>texte minuscule illisible sur le côté</span></div><figcaption><i class="n">✗</i> À éviter : très allongé, texte minuscule</figcaption></figure>
      </div>
      </div>
      <div class="imgtips" data-shareonly hidden><b>Ton image est publiée telle quelle sur WhatsApp, Telegram, Facebook…</b><small>Choisis un visuel <b>carré (1080 × 1080)</b> ou <b>vertical (1080 × 1920)</b> comme un statut : un texte court et gros, un appel clair (« Commande ton affiche »), des couleurs vives. Une vidéo de 50 secondes maximum marche très bien aussi.</small>
       <div class="imgex" aria-hidden="true"><figure><div class="ex ex-ok"><b>-30 %</b><span>Boutique Kofi</span><u>Commande</u></div><figcaption><i class="y">✓</i> Carré</figcaption></figure><figure><div class="ex ex-v"><b>-30 %</b><span>Boutique Kofi</span><u>Commande</u></div><figcaption><i class="y">✓</i> Vertical, comme un statut</figcaption></figure><figure><div class="ex ex-no"><span>texte minuscule illisible</span></div><figcaption><i class="n">✗</i> À éviter</figcaption></figure></div></div>
      <div class="exg">
       <div class="exg-h"><b>Exemples d'annonces réussies</b><small>Une photo vivante, un message court écrit en gros, ton logo et un bouton clair. Choisis le format qui te ressemble : ton visuel s'affiche toujours en entier.</small></div>
       <div class="exg-row">
        <figure><img src="/img/ads/exemples/carree.webp" width="540" height="540" loading="lazy" alt="Exemple d'annonce carrée"><figcaption><b>Carrée</b> 1080 × 1080<small>la plus polyvalente</small></figcaption></figure>
        <figure><img src="/img/ads/exemples/portrait.webp" width="432" height="540" loading="lazy" alt="Exemple d'annonce portrait"><figcaption><b>Portrait</b> 1080 × 1350<small>cartes du fil</small></figcaption></figure>
        <figure><img src="/img/ads/exemples/verticale.webp" width="360" height="640" loading="lazy" alt="Exemple d'affiche verticale"><figcaption><b>Verticale</b> 1080 × 1920<small>affiche plein écran, statuts</small></figcaption></figure>
        <figure class="w"><img src="/img/ads/exemples/paysage.webp" width="600" height="314" loading="lazy" alt="Exemple d'annonce paysage"><figcaption><b>Paysage</b> 1200 × 628<small>rectangles, ordinateur</small></figcaption></figure>
        <figure class="car"><div><img src="/img/ads/exemples/carrousel1.webp" width="300" height="300" loading="lazy" alt="Carrousel, image 1"><img src="/img/ads/exemples/carrousel2.webp" width="300" height="300" loading="lazy" alt="Carrousel, image 2"><img src="/img/ads/exemples/carrousel3.webp" width="300" height="300" loading="lazy" alt="Carrousel, image 3"></div><figcaption><b>Carrousel</b> 2 à 5 images<small>un message par image</small></figcaption></figure>
        <figure><img src="/img/ads/exemples/gif-anime.gif" width="300" height="300" loading="lazy" alt="Exemple de GIF animé"><figcaption><b>GIF animé</b> 4 Mo au plus<small>une petite vidéo muette</small></figcaption></figure>
        <figure><video src="/img/ads/exemples/video.mp4" poster="/img/ads/exemples/video-affiche.webp" width="360" height="640" muted loop playsinline autoplay preload="none" aria-label="Exemple de vidéo verticale"></video><figcaption><b>Vidéo</b> verticale, 50 s au plus<small>le message dès la 1re seconde</small></figcaption></figure>
       </div>
      </div>
      <div class="bnbox" data-adsonly>
       <div class="bnhd"><b>Bannières prêtes à l'emploi</b><span class="bnbadge">Plus de vues et de visites</span></div>
       <p class="bnwhy"><b>Une annonce complète est montrée plus souvent.</b> Sur un emplacement d'une taille donnée, les annonces qui ont une bannière prête à cette taille <b>passent en premier</b>, et elle s'affiche nette, en entier, telle que tu l'as dessinée. Chaque format fourni, c'est un emplacement de plus où ton annonce est prioritaire. <b>Nous les créons pour toi à partir de ton image</b> dès que tu la choisis ; tu peux remplacer chacune par la tienne.</p>
       <div class="bnprog" aria-live="polite"><span id="bn-count">0 format sur 4</span><i><b id="bn-bar"></b></i></div>
       <p class="bnauto" id="bn-auto" role="status" hidden></p>
       <p>Tes propres bannières, comme sur Google AdMob : JPG, PNG, WebP ou GIF animé, 500 Ko au plus, à la taille exacte ou au double pour les écrans nets (ex. 1456 × 180). Sans bannière à la bonne taille, ton image et ton texte sont mis en page automatiquement.</p>
       <div class="bnrow"><label for="bn-b728x90"><b>Leaderboard</b> <i>728 × 90</i><small>haut ou bas des pages sur ordinateur</small><img class="bnex" src="/img/ads/exemples/b728x90.webp" width="728" height="90" loading="lazy" alt="Exemple de bannière 728 × 90"></label><input id="bn-b728x90" data-k="b728x90" type="file" accept="image/jpeg,image/png,image/webp,image/gif"><span class="bt" id="bt-b728x90"></span></div><div class="bnrow"><label for="bn-b320x100"><b>Grande bannière</b> <i>320 × 100</i><small>téléphone, dans les pages</small><img class="bnex" src="/img/ads/exemples/b320x100.webp" width="320" height="100" loading="lazy" alt="Exemple de bannière 320 × 100"></label><input id="bn-b320x100" data-k="b320x100" type="file" accept="image/jpeg,image/png,image/webp,image/gif"><span class="bt" id="bt-b320x100"></span></div><div class="bnrow"><label for="bn-b320x50"><b>Mini bannière</b> <i>320 × 50</i><small>bas des applications</small><img class="bnex" src="/img/ads/exemples/b320x50.webp" width="320" height="50" loading="lazy" alt="Exemple de bannière 320 × 50"></label><input id="bn-b320x50" data-k="b320x50" type="file" accept="image/jpeg,image/png,image/webp,image/gif"><span class="bt" id="bt-b320x50"></span></div><div class="bnrow"><label for="bn-b300x250"><b>Rectangle moyen</b> <i>300 × 250</i><small>dans le contenu</small><img class="bnex" src="/img/ads/exemples/b300x250.webp" width="300" height="250" loading="lazy" alt="Exemple de bannière 300 × 250"></label><input id="bn-b300x250" data-k="b300x250" type="file" accept="image/jpeg,image/png,image/webp,image/gif"><span class="bt" id="bt-b300x250"></span></div>
      </div>
      <input id="f-file" type="file" accept="image/jpeg,image/png,image/webp,image/gif,video/mp4,video/quicktime" multiple hidden></div></div>
     <div class="adfs adstep" data-step="3" hidden><h3><i>3</i> Destination</h3>
      <p class="adcallout" id="f-btn-note"></p>
      <label class="fl" for="f-price" id="f-price-l" hidden>Prix du produit, en francs CFA <small>(affiché dans l'annonce ; il doit être celui de la page)</small><input id="f-price" type="number" min="1" max="99999999" inputmode="numeric" placeholder="12500"></label>
      <label class="fl" for="f-link" id="f-link-l">Lien du bouton<input id="f-link" inputmode="url" autocomplete="off" placeholder="https://tonsite.com"></label>
      <label class="fl" for="f-link-ios" id="f-link-ios-l" hidden>Lien App Store (iPhone)<input id="f-link-ios" inputmode="url" autocomplete="off" placeholder="https://apps.apple.com/app/…"></label>
      <p class="adnote" id="f-link-hint"></p></div>
     <div class="adfs adstep" data-step="4" hidden><h3><i>4</i> Diffusion</h3>
      <h4 class="adsub-h">À qui s'adresse ton annonce ?</h4>
     <div class="adchips" id="f-countries">${countries.map(([c, l], n) => `<span class="${n === 0 ? 'on' : ''}" data-v="${c}">${l}</span>`).join('')}</div>
     <select class="catpick-add" id="f-more-countries" aria-label="Ajouter un autre pays" style="margin-top:10px"><option value="">+ Autre pays…</option></select>
     <div class="fl" data-adsonly><span>Langues <small>(facultatif : toutes si rien n'est choisi)</small></span><div class="adchips" id="f-langs"><span data-v="fr">Français</span><span data-v="en">Anglais</span><span data-v="pt">Portugais</span></div></div>
     <div class="fl" data-adsonly><span>Appareils <small>(facultatif)</small></span><div class="adchips" id="f-devs"><span data-v="mobile">Téléphone</span><span data-v="desktop">Ordinateur</span></div></div>
     <details class="adfold" data-adsonly><summary>Types de sites et d'applications <small>(facultatif)</small></summary><div class="adchips" id="f-types">${PUB_CATS.map(([k, l]) => `<span data-v="${k}">${l}</span>`).join('')}</div></details>
     <p class="adnote" data-adsonly>C'est toi qui définis à qui s'adresse ton annonce, et nous le respectons : au plus <b>40 %</b> des vues peuvent venir d'autres pays que ceux choisis. Le pays du visiteur est déterminé par nos serveurs, jamais par le site qui affiche l'annonce.</p>
      <h4 class="adsub-h">Où la diffuser ?</h4>
      <p class="adnote">Trois options, que tu peux <b>cumuler</b>. Chacune a son budget, payé avec ton solde annonceur<span id="f-bal"></span> ; ce qui n'est pas dépensé te revient à la fin de l'annonce. <b>Il faut au moins une option</b> : l'annonce gratuite n'existe plus.</p>
      <label class="dfopt" for="o-app-on"><input type="checkbox" id="o-app-on"><span class="dfmain"><b>Dans Afrolook</b><small>Tu paies les affichages mesurés (prix pour 1 000 vues, selon le format). Chaque vue est comptée par nos serveurs.</small></span>
       <span class="dfbud"><input id="o-app-v" type="number" min="1000" max="5000000" step="500" value="5000" aria-label="Budget dans Afrolook, en francs"> F</span><small class="dfest" id="o-app-e"></small></label>
      <label class="dfopt" for="o-net-on"><input type="checkbox" id="o-net-on"><span class="dfmain"><b>Sites et applications partenaires</b><small>Ton annonce s'affiche aussi chez nos diffuseurs, dans leurs formats (bannière, carte, vidéo, plein écran…). Même mesure, même prix.</small></span>
       <span class="dfbud"><input id="o-net-v" type="number" min="1000" max="5000000" step="500" value="5000" aria-label="Budget chez les partenaires, en francs"> F</span><small class="dfest" id="o-net-e"></small></label>
      <label class="dfopt" for="o-share-on"><input type="checkbox" id="o-share-on"><span class="dfmain"><b>Partage à la visite</b><small>Des personnes partagent ton annonce sur WhatsApp, Telegram et Facebook et gagnent à chaque visite valide. Tu paies l'audience à atteindre. Elle apparaît dans l'onglet Tâches de l'application.</small></span>
       <span class="dfbud"><input id="o-share-v" type="number" min="1000" max="5000000" step="1000" value="10000" aria-label="Personnes à atteindre"> pers.</span><small class="dfest" id="o-share-e"></small></label>
      <label class="fl" id="f-sbrand-l" for="f-sbrand" hidden>Marque affichée <small>(équipe : ex. SlashAtlas)</small><input id="f-sbrand" maxlength="60" autocomplete="off" placeholder="SlashAtlas"></label>
      <p class="fl-note" id="f-days-l">Pas de durée à choisir : <b>tout repose sur ton budget</b>. Ton annonce est diffusée jusqu'à ce que le budget de chaque option soit dépensé, que ce soit dans Afrolook, chez nos sites et applications partenaires ou par le partage à la visite.</p>
      <div class="sharebox"><b id="f-sum-t">0 F</b><small id="f-sum-n"></small></div></div>
     <label class="dfopt" id="f-nr-l" hidden><input type="checkbox" id="f-nr"><span class="dfmain"><b>J’ai compris la règle de remboursement</b><small>Une fois mon annonce validée, il n’y a plus de remboursement. Je peux l’arrêter et la relancer à tout moment, sauf si l’équipe la bloque. Si elle est refusée, annulée avant validation ou arrêtée par l’équipe, le budget non dépensé revient sur mon solde.</small></span></label>
     <div class="adneed" id="f-need" role="alert" hidden><p id="f-need-t"></p><button class="btn btn-primary adbig" type="button" id="f-need-go">Recharger maintenant</button>${supportLine("Bonjour, j'ai un problème pour recharger mon solde annonceur sur Afrolook Ads.", "Un souci de paiement ?")}</div>
     <p class="aderr" id="aderr" role="alert" hidden></p>
     <div class="adnav"><button class="btn btn-line adbig" type="button" id="f-prev" hidden>← Retour</button><button class="btn btn-primary adbig" type="button" id="f-next">Continuer</button></div>
    <div class="adsub" id="f-subrow" hidden><div><b id="f-sub-t">0 F</b><small id="f-quota">Validation par notre équipe avant diffusion</small></div><button class="btn btn-primary adbig" id="f-send" type="submit">Envoyer pour validation</button></div>
   </form>
   <aside class="adprev"><span class="kicker">Aperçu en direct</span><div id="pvx" class="pvx" aria-live="polite"></div>
    <div class="adprev-n">${ico('shield', 18)}<span id="pv-note">Choisis au moins une option de diffusion pour voir où ton annonce sera diffusée.</span></div>
    <div class="adprev-n" data-shareonly hidden>${ico('shield', 18)}<span>Ton annonce sera partagée par des personnes <b>validées par notre équipe</b> sur WhatsApp, Telegram, Facebook… Seules les visites valides sont comptés.</span></div></aside>
  </div></div>

  <div id="tab-solde" hidden><div class="admine">
   <div class="walbox"><div><small>Solde annonceur</small><b id="wal-bal">—</b><span>Ce solde sert <b>uniquement</b> à payer tes campagnes sur Afrolook Ads. Il est séparé de ton compte dans l’application (pièces, gains) : aucun lien entre les deux.</span></div><button class="btn btn-primary adbig" id="wal-topup" type="button">Recharger</button></div>
   ${supportLine("Bonjour, j'ai une question sur mon solde annonceur Afrolook Ads.", "Une question sur ton solde ou un paiement ?")}
   <h3 class="walh">Mes mouvements</h3>
   <div class="waltx" id="wal-tx"><p class="adempty">Chargement…</p></div>
   <p class="adnote">Une campagne <b>validée n’est plus remboursable</b> : tu peux l’arrêter et la relancer à tout moment. Refusée, annulée avant validation ou arrêtée par notre équipe, le budget non dépensé est <b>remboursé sur ce solde</b>.</p>
  </div></div>

  <div id="tab-profil" hidden><form class="adform adprof" id="adprof" novalidate>
   <div class="adfs"><h3><i>1</i> Ta marque et ton logo</h3>
    <div class="logo-up"><label class="logo-box" for="f-logo" id="logo-pv"><span>Logo</span></label>
     <div class="logo-t"><b>Le logo de ta marque</b><small>PNG, JPG ou WebP, fond transparent conseillé. Il est affiché comme partenaire une fois ton profil validé par notre équipe.</small>
      <div class="logo-r"><label class="btn btn-line adsm" for="f-logo">Choisir un logo</label><span class="st wait" id="logo-st" hidden></span></div><p class="aderr" id="logo-why" hidden></p></div>
     <input id="f-logo" type="file" accept="image/png,image/jpeg,image/webp" hidden></div>
    <label class="fl" for="f-brand">Nom de la marque<input id="f-brand" maxlength="60" autocomplete="organization" placeholder="Ex. Kofi Studio"></label>
    <label class="fl" for="f-sector">Secteur d'activité <small>(facultatif)</small><select id="f-sector"><option value="">Choisir…</option>${SECTORS.map(([k, l]) => `<option value="${k}">${l}</option>`).join('')}</select></label></div>
   <div class="adfs"><h3><i>2</i> Où et comment te joindre</h3>
    <label class="fl" for="f-pcountry">Pays<select id="f-pcountry">${COUNTRIES.map(([c, l]) => `<option value="${c}">${l}</option>`).join('')}</select></label>
    <label class="fl" for="f-city">Ville <small>(facultatif)</small><input id="f-city" maxlength="60" autocomplete="address-level2" placeholder="Ex. Lomé"></label>
    <label class="fl" for="f-site">Site web <small>(facultatif)</small><input id="f-site" inputmode="url" placeholder="https://tonsite.com"></label>
    <label class="fl" for="f-wa">WhatsApp pour te contacter <small>(avec l'indicatif)</small><input id="f-wa" inputmode="tel" placeholder="+228 90 00 00 00"></label>
    <label class="fl" for="f-about">Ce que fait ta marque <small>(20 à 200 caractères)</small><textarea id="f-about" rows="3" maxlength="200" placeholder="Ex. Boutique de vêtements africains modernes, livraison à Lomé et Cotonou."></textarea></label></div>
   <label class="adcheck"><input type="checkbox" id="f-consent"><span>J'accepte que le nom et le logo de ma marque soient affichés comme partenaire sur Afrolook Ads, après validation de mon profil par l'équipe.</span></label>
   <p class="aderr" id="perr" role="alert" hidden></p>
   <div class="adsub"><div><b>Profil de marque</b><small>Obligatoire avant ta première annonce.</small></div><button class="btn btn-primary adbig" id="p-send" type="submit">Enregistrer mon profil</button></div>
  </form></div>

  <div id="tab-mes" hidden><div class="admine"><h2 class="h2" style="font-size:clamp(24px,3vw,34px)">Mes annonces <small class="adcount" id="myquota"></small></h2>
   <div class="addash" id="mylist" style="margin-top:18px"><p class="adempty">Chargement…</p></div></div>
   <div class="admine" id="sharemine" hidden><h2 class="h2" style="font-size:clamp(24px,3vw,34px)">Mes campagnes Partage</h2>
    <div class="adstack" id="sharelist" style="margin-top:18px"></div></div></div>
 </div>
</div></section>
<dialog class="addlg" id="adtopup" aria-label="Recharger mon solde"><div class="addlg-in"><button class="addlg-x" type="button" id="adtopup-x" aria-label="Fermer">×</button>
 <form class="topform" id="topform" novalidate>
  <h2>Recharger mon solde</h2>
  <p class="adnote" id="top-need" hidden></p>
  <label class="fl" for="top-amt">Montant à ajouter à ton solde (FCFA)<input id="top-amt" type="number" min="1000" max="2000000" step="500" value="10000" inputmode="numeric"></label>
  <div class="adchips" id="top-quick"><span data-v="5000">5 000</span><span data-v="10000">10 000</span><span data-v="25000">25 000</span><span data-v="50000">50 000</span></div>
  <div class="adtype" id="top-method"><label class="on" data-v="momo"><b>Mobile Money</b><small>MTN, Moov, Orange, Wave…</small></label><label data-v="card"><b>Carte bancaire</b><small>Visa, Mastercard</small></label></div>
  <div id="top-momo">
   <label class="fl" for="top-op">Opérateur <small>(celui de ton numéro : même pays, même réseau)</small><select id="top-op"></select></label>
   <label class="fl" for="top-phone">Numéro Mobile Money <small>(l'indicatif du pays est ajouté tout seul)</small><input id="top-phone" type="tel" inputmode="tel" autocomplete="tel" placeholder="70 87 02 40"></label>
   <label class="fl" id="top-otp-l" for="top-otp" hidden>Code OTP <small>(à générer sur ton téléphone avec le code USSD de l’opérateur)</small><input id="top-otp" autocomplete="one-time-code"></label>
  </div>
  <div id="top-card" hidden>
   <div class="topgrid"><label class="fl" for="top-fn">Prénom<input id="top-fn" autocomplete="given-name"></label><label class="fl" for="top-ln">Nom<input id="top-ln" autocomplete="family-name"></label></div>
   <div class="topgrid"><label class="fl" for="top-city">Ville<input id="top-city" autocomplete="address-level2"></label><label class="fl" for="top-zip">Code postal<input id="top-zip" autocomplete="postal-code"></label></div>
   <div class="topgrid"><label class="fl" for="top-cc">Pays <small>(2 lettres : TG, BJ, CI…)</small><input id="top-cc" maxlength="2" autocomplete="country" placeholder="TG"></label><label class="fl" for="top-cphone">Téléphone<input id="top-cphone" type="tel" autocomplete="tel"></label></div>
   <label class="topterms"><input type="checkbox" id="top-terms"> <span>J’accepte que ce paiement par carte soit débité en dollars et qu’il serve à recharger mon solde annonceur, utilisable uniquement pour payer mes campagnes sur Afrolook Ads.</span></label>
  </div>
  <div id="top-app" class="topapp" hidden>
   <b>Pour payer par carte bancaire, passe par l’application Afrolook.</b>
   <p>Le paiement par carte n’est plus proposé sur le site. Tu peux quand même recharger ton solde annonceur avec ta carte, depuis l’application, via Google Play (Android) ou l’App Store (iPhone, avec Apple Pay) :</p>
   <ol><li>Ouvre l’application Afrolook et connecte-toi avec <b>le même compte</b> que sur ce site (la même adresse e-mail).</li>
    <li>Va dans <b>Profil › Mon espace › Publicité</b>, puis touche l’icône <b>portefeuille</b> en haut à droite : c’est l’écran <b>Solde annonceur</b>.</li>
    <li>Choisis le montant et paie avec Google Play, ou avec l’App Store et Apple Pay sur iPhone. Le solde est ajouté tout de suite et tu le retrouves ici.</li></ol>
   <a class="btn btn-primary adbig" href="/ads/recharge-application/">Voir le guide en images</a>
   <small>Pas d’application Afrolook ? Choisis Mobile Money ci-dessus.</small>
  </div>
  <div class="sharebox" id="top-quote"><b>—</b><small></small></div>
  <p class="aderr" id="top-err" role="alert" hidden></p>
  <p class="adstatus" id="top-wait" role="status" hidden></p>
  <button class="btn btn-primary adbig" id="top-go" type="submit">Payer</button>
  <div id="top-support">${supportLine("Bonjour, j'ai un souci avec la recharge de mon solde annonceur sur Afrolook Ads.", "Un souci avec ta recharge ?")}</div>
 </form></div></dialog>
<dialog class="addlg" id="addetail" aria-label="Détail de l'annonce"><div class="addlg-in"><button class="addlg-x" type="button" id="addetail-x" aria-label="Fermer">×</button><div id="addetail-body"></div></div></dialog>
<script src="/ads/tag.js?v=__ASSET_V__" defer></script>
<script src="/js/ads.js?v=__ASSET_V__" type="module"></script>`;
}

// ───────── espace diffuseur (page dynamique : connexion Google, profil, sites et applications) ─────────
export function adsPublisherSpace(fbConfig, api) {
  const countries = [['TG', 'Togo'], ['CI', 'Côte d\'Ivoire'], ['BJ', 'Bénin'], ['SN', 'Sénégal'], ['CM', 'Cameroun'], ['BF', 'Burkina Faso'], ['ML', 'Mali'], ['GN', 'Guinée'], ['GA', 'Gabon'], ['CD', 'RD Congo'], ['NE', 'Niger'], ['FR', 'France']];
  return `${adsSubnav('diffuseur')}<section class="adsp"><div class="wrap" id="pubspace" data-api="${api}" data-rules="${RULES.version}">
 <script type="application/json" id="fbcfg" data-space="${api}/ads/api/space">${JSON.stringify(fbConfig)}</script>
 <div class="adsp-top"><div><span class="kicker">Afrolook Ads</span><h1 class="h2" style="margin-top:6px">Mon espace diffuseur</h1></div>
  <div class="adsp-user" id="adsp-user" hidden><i class="admk-av" id="u-av">K</i><span><b id="u-name"></b><small id="u-mail"></small></span><button class="adlinkbtn" id="signout" type="button">Déconnexion</button></div></div>
 <p class="adstatus" id="adstatus" role="status" aria-live="polite" hidden></p>
 ${supportLine("Bonjour, j'ai besoin d'aide dans mon espace diffuseur Afrolook Ads.")}

 <div class="adways" id="adways"><article class="adway on"><span class="adway-t">Nouveau · sans site ni application</span><h2>Partage des annonces avec les jobs Afrolook</h2><p>Tu as une audience sur WhatsApp, Telegram, Facebook ou TikTok ? Fais les tâches de partage : tu publies une annonce avec ton lien personnel et tu es payé pour chaque visite valide. Ton profil de partageur est validé par notre équipe avant ta première mission.</p><a class="btn btn-primary" href="/gagner/#jobs">Voir comment ça marche</a></article>
  <article class="adway"><span class="adway-t">Tu as un site ou une application</span><h2>Affiche les annonces chez toi</h2><p>Ajoute ton site ou ton application : après validation, tu reçois ton identifiant publicitaire et les annonces s'affichent chez toi.</p><a class="adlinkbtn" href="#adgate">Créer mon profil de diffuseur</a></article></div>
 <div class="adgate" id="adgate"><div class="adgate-c">${ico('globe', 34)}<h2>Affiche les annonces Afrolook Ads chez toi</h2>
  <p>Tu as un site ou une application en ligne ? Connecte-toi avec Google, crée ton profil de diffuseur, puis ajoute chaque site ou application : après validation par notre équipe, chacun reçoit son <b>identifiant publicitaire</b>.</p>
  <button class="btn btn-primary adbig" id="signin" type="button">${G} Continuer avec Google</button><small>Quand l'offre Réseau sera ouverte, tu recevras 65 % du budget des annonces affichées chez toi.</small><p class="adnote"><a href="/ads/diffuseur/documentation/">Documentation d'intégration</a> · <a href="/ads/diffuseur/regles/">Règles des diffuseurs</a></p></div></div>

 <div id="adapp" hidden>
  <div class="pubaud"><div><small>Audience du réseau Afrolook Ads</small><b id="aud-total">plus de 3 millions de personnes</b></div><p>Nos plateformes, les sites et applications de nos partenaires, et les groupes et canaux très suivis de nos partageurs.</p></div>
  <div class="profban" id="profban" role="status" hidden></div>
  <div class="adkpis" id="pubkpis" aria-live="polite"><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div></div>
  <div class="adtabs"><a class="on" href="#tab-profil" data-tab="profil">Mon profil <i id="pbadge">!</i></a><a href="#tab-sites" data-tab="sites">Mes sites et applications <i id="pcount">0</i></a><a href="#tab-gains" data-tab="gains">Mes gains <i id="gcount">0 F</i></a></div>

  <div id="tab-profil"><div class="adform-g">
   <form class="adform" id="pform" novalidate>
    <div class="adfs"><h3><i>1</i> Toi ou ton entreprise</h3>
     <div class="logo-up"><label class="logo-box" for="p-logo" id="pl-pv"><span>Logo</span></label>
      <div class="logo-t"><b>Ton logo</b><small>Obligatoire. PNG, JPG ou WebP, fond transparent conseillé. Il est affiché parmi nos partenaires diffuseurs une fois ton profil validé par notre équipe.</small>
       <div class="logo-r"><label class="btn btn-line adsm" for="p-logo">Choisir un logo</label></div><p class="aderr" id="pl-need" hidden>Ton profil n'a pas encore de logo : ajoute-le pour pouvoir ajouter des sites et des applications.</p></div>
      <input id="p-logo" type="file" accept="image/png,image/jpeg,image/webp" hidden></div>
     <div class="adbtn" id="p-type"><label class="on" data-v="individual">Particulier</label><label data-v="company">Entreprise</label></div>
     <label class="fl" for="p-name">Nom ou nom de l'entreprise<input id="p-name" maxlength="80" autocomplete="organization"></label>
     <label class="fl" for="p-country">Pays<select id="p-country">${countries.map(([c, l]) => `<option value="${c}">${l}</option>`).join('')}</select></label>
     <label class="fl" for="p-city">Ville<input id="p-city" maxlength="60" autocomplete="address-level2"></label></div>
    <div class="adfs"><h3><i>2</i> Contact</h3>
     <label class="fl" for="p-phone">WhatsApp, avec l'indicatif<input id="p-phone" inputmode="tel" placeholder="+228 90 00 00 00"></label>
     <label class="fl" for="p-web">Site web <small>(facultatif)</small><input id="p-web" inputmode="url" placeholder="https://tonsite.com"></label>
     <label class="fl" for="p-about">Que fais-tu ? <small>(300 caractères)</small><textarea id="p-about" rows="3" maxlength="300" placeholder="Présente ton activité, tes sites ou tes applications."></textarea></label></div>
    <div class="warn" id="p-rules-new" hidden><b>Les règles ont changé.</b> Lis-les puis accepte-les pour pouvoir ajouter un site ou une application. <button class="btn btn-primary adsm" id="p-rules-accept" type="button">J'accepte la nouvelle version</button></div>
    <details class="adrules" id="p-rules"><summary>Lire les règles des diffuseurs <small>version ${RULES.version}</small></summary><div class="rules">${rulesHtml()}</div></details>
    <label class="adcheck"><input type="checkbox" id="p-consent"><span>J'accepte que mon nom et mon logo soient affichés comme partenaire diffuseur sur Afrolook Ads, après validation de mon profil par l'équipe.</span></label>
    <label class="adcheck"><input type="checkbox" id="p-terms"><span>J'ai lu et j'accepte les <a href="/ads/diffuseur/regles/" target="_blank" rel="noopener">règles des diffuseurs</a> (version ${RULES.version}) : audience mesurée par Afrolook Ads et comparée à ma déclaration, annonces validées, catégories que j'accepte, aucun clic sur mes propres annonces, aucun trafic acheté ou automatique, rémunération selon l'offre Réseau.</span></label>
    <p class="aderr" id="perr" role="alert" hidden></p>
    <div class="adsub"><div><b id="p-state">Profil à valider</b><small>Notre équipe valide chaque profil avant de traiter tes sites et applications.</small></div><button class="btn btn-primary adbig" id="p-send" type="submit">Envoyer mon profil</button></div>
   </form>
   <aside class="adprev"><span class="kicker">Comment ça marche</span><ol class="adsteps"><li><b>Ton profil</b> est validé par notre équipe.</li><li>Tu <b>ajoutes tes sites et applications</b> (en ligne obligatoirement).</li><li>Chacun est <b>accepté ou refusé</b> séparément.</li><li>Il reçoit son <b>identifiant publicitaire</b> (ap_…).</li><li>Tu intègres la balise ou le composant fourni, et tu suis tes statistiques ici.</li></ol><p class="adnote"><a href="/ads/diffuseur/documentation/">Documentation d'intégration</a> · <a href="/ads/diffuseur/regles/">Règles des diffuseurs</a></p></aside>
  </div></div>

  <div id="tab-sites" hidden><div class="adform-g adsites">
   <div class="adsites-l"><div class="adsites-h"><h2 class="h2" style="font-size:clamp(24px,3vw,34px)">Mes sites et applications</h2><a class="btn btn-primary adsm adsites-add" href="#propform">+ Ajouter</a></div>
    <p class="adsites-sub">Chaque site ou application doit être <b>en ligne</b>. Notre équipe le vérifie, puis l'accepte ou le refuse séparément ; il reçoit alors son identifiant publicitaire.</p>
    <div class="pubprops" id="plist" style="margin-top:18px"><p class="adempty">Chargement…</p></div></div>
   <form class="adform adform-sites" id="propform" novalidate>
    <div class="adfs"><h3><i>1</i> Que veux-tu ajouter ?</h3>
     <div class="adbtn adseg" id="q-kind"><label class="on" data-v="site">Site web</label><label data-v="app">Application</label></div>
     <div class="adrow2"><label class="fl" for="q-name">Nom<input id="q-name" maxlength="80" placeholder="Ex. Kofi Sport"></label>
      <label class="fl" for="q-cat">Type<select id="q-cat">${PUB_CATS.map(([k, l]) => `<option value="${k}">${l}</option>`).join('')}</select></label></div>
     <div class="logo-up"><label class="logo-box" for="q-img" id="qi-pv"><span>Image</span></label>
      <div class="logo-t"><b>Image du site ou de l'application</b><small>Obligatoire : ton logo, une capture d'écran ou toute image qui le représente (PNG, JPG ou WebP). Notre équipe la regarde pour valider ta demande.</small>
       <div class="logo-r"><label class="btn btn-line adsm" for="q-img">Choisir une image</label></div></div>
      <input id="q-img" type="file" accept="image/png,image/jpeg,image/webp" hidden></div>
     <label class="fl" for="q-url" id="q-site">Adresse du site <small>(https, en ligne)</small><input id="q-url" inputmode="url" placeholder="https://tonsite.com"></label>
     <div id="q-app" hidden><div class="adrow2"><label class="fl" for="q-and">Lien Google Play <small>(si Android)</small><input id="q-and" inputmode="url" placeholder="https://play.google.com/store/apps/details?id=…"></label>
      <label class="fl" for="q-ios">Lien App Store <small>(si iPhone)</small><input id="q-ios" inputmode="url" placeholder="https://apps.apple.com/…/id123456789"></label></div></div></div>
    <div class="adfs"><h3><i>2</i> Ton audience</h3>
     <div class="fl"><span>Pays de ton audience <small>(tous les pays du monde sont possibles)</small></span><div class="cpick" id="q-countries"></div></div>
     <div class="adrow2"><label class="fl" for="q-aud">Personnes différentes par mois<input id="q-aud" type="number" min="100" step="100" inputmode="numeric" placeholder="Ex. 25000"></label>
      <label class="fl" for="q-ses">Pages vues ou sessions par mois <small>(facultatif)</small><input id="q-ses" type="number" min="0" step="100" inputmode="numeric"></label></div>
     <label class="fl" for="q-desc">Décris ton site ou ton application <small>(20 à 400 caractères)</small><textarea id="q-desc" rows="3" maxlength="400"></textarea></label></div>
    <div class="adfs"><h3><i>3</i> Ce que tu acceptes d'afficher</h3>
     <div class="fl"><span>Catégories d'annonces <small>(sélection multiple)</small></span>${catChecks('qcat', 'q-cats')}</div>
     <p class="adcallout">Seules ces catégories s'affichent chez toi. Les catégories sensibles (finance, paris, alcool, médicaments, rencontres, contenu sensuel, politique, religion…) ne s'affichent <b>jamais</b> sans ton accord : ajoute-les seulement si tu les acceptes. Tu peux changer ce choix à tout moment.</p></div>
    <p class="adnote">L'audience que tu déclares est contrôlée par Afrolook Ads ; notre équipe retient le chiffre validé.</p>
    <p class="aderr" id="qerr" role="alert" hidden></p>
    <button class="btn btn-primary adbig" id="q-send" type="submit">Envoyer la demande</button>
   </form>
  </div></div>

  <div id="tab-gains" hidden style="display:grid;gap:16px">
   <div class="adkpis" id="g-kpis" aria-live="polite"></div>
   <p class="adnote" id="g-intro">Tes gains viennent des <b>vues valides des annonces payantes de l'offre Réseau</b> affichées sur tes sites et applications : 65 % du prix du format. Ils sont <b>bloqués 30 jours</b>, puis disponibles. Une <b>réserve de 10 %</b> est gardée 90 jours. Retrait minimum : 10 000 F, sur Mobile Money. Les annonces gratuites s'affichent et se comptent, mais ne rapportent rien.</p>
   <div class="adfs" id="g-withdraw"><h3>Retirer mes gains</h3>
    <div class="adrow2"><label class="fl" for="g-phone">Numéro Mobile Money, avec l'indicatif<input id="g-phone" inputmode="tel" autocomplete="tel" placeholder="+228 90 00 00 00"></label>
     <label class="fl" for="g-op">Opérateur<select id="g-op"></select></label></div>
    <div class="adsub"><div><b id="g-amount">0 F</b><small id="g-sub">Chargement…</small></div><button class="btn btn-primary adbig" id="g-send" type="button" disabled>Demander le retrait</button></div></div>
   <div class="adfs"><h3>Mes demandes de retrait</h3><div id="g-payouts"><p class="adempty">Chargement…</p></div></div>
   <div class="adfs"><h3>Détail par site ou application</h3><div id="g-detail"><p class="adempty">Chargement…</p></div></div>
  </div>
 </div>
</div></section>
<script src="/js/ads.js?v=__ASSET_V__" type="module"></script>`;
}

// ───────── administration de la régie (page réservée aux administrateurs, non indexée) ─────────
export function adsAdminSpace(fbConfig, api) {
  return `${adminNav('regie')}<section class="adsp"><div class="wrap" id="regieadmin" data-api="${api}">
 <script type="application/json" id="fbcfg" data-space="${api}/ads/api/space">${JSON.stringify(fbConfig)}</script>
 <div class="adsp-top"><div><span class="kicker">Afrolook Ads</span><h1 class="h2" style="margin-top:6px">Administration de la régie</h1></div>
  <div class="adsp-user" id="adsp-user" hidden><i class="admk-av" id="u-av">A</i><span><b id="u-name"></b><small id="u-mail"></small></span><button class="adlinkbtn" id="signout" type="button">Déconnexion</button></div></div>
 <p class="adstatus" id="adstatus" role="status" aria-live="polite" hidden></p>
 <div class="adgate" id="adgate"><div class="adgate-c">${ico('shield', 34)}<h2>Réservé à l'équipe Afrolook Ads</h2>
  <p>Connecte-toi avec ton compte Google administrateur. Tu pourras voir tous les annonceurs, tous les diffuseurs et leurs sites ou applications, et les valider ou les refuser.</p>
  <button class="btn btn-primary adbig" id="signin" type="button">${G} Continuer avec Google</button></div></div>
 <div id="adapp" hidden>
  <div class="adkpis adkpis-adm" id="rg-kpis" aria-live="polite"><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div><div class="adk adk-load"><small>&nbsp;</small><b>&nbsp;</b><span>&nbsp;</span></div></div>
  <div class="adtabs" id="rg-tabs"></div>
  <div class="rg-filters" id="rg-filters"></div>
  <div class="rg-list" id="rg-list"></div>
 </div>
</div></section>
<script src="/js/ads.js?v=__ASSET_V__" type="module"></script>`;
}
