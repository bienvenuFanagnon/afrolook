// Afrolook Ads : guide « Recharger mon solde annonceur depuis l'application » (carte bancaire via Google Play sur Android ou l'App Store sur iPhone).
// Les écrans sont des reproductions de ceux de l'application (lib/pages/user/profile/profile.dart, user_my_advertisements_page.dart,
// advertiser_wallet_page.dart). Règle du propriétaire (28/12/2026, confirmée) : les offres affichent le prix de la boutique avec la mention « il inclut les frais bancaires ».
import { adsSubnav } from './ads.mjs';

export const RECHARGE_META = {
  title: 'Recharger mon solde annonceur par carte depuis l\'application | Afrolook Ads',
  desc: 'Guide en images : recharger ton solde annonceur Afrolook Ads avec ta carte bancaire ou Apple Pay depuis l\'application (Android ou iPhone), avec le même compte que sur le site.',
};

const I = {
  user: '<path d="M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21c0-4 3.6-6 8-6s8 2 8 6"/>',
  wallet: '<path d="M3 7a2 2 0 0 1 2-2h13v3M3 7v11a2 2 0 0 0 2 2h14a1 1 0 0 0 1-1v-9a1 1 0 0 0-1-1H5a2 2 0 0 1-2-2zM16 14h2"/>',
  card: '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M3 10h18"/>',
  star: '<path d="M12 3l2.6 5.6 6 .7-4.5 4.1 1.2 6L12 16.4 6.7 19.4l1.2-6L3.4 9.3l6-.7z"/>',
  mark: '<path d="M6 4h12v17l-6-4-6 4z"/>',
  chan: '<path d="M4 5h16v11H9l-5 4z"/>',
  shop: '<path d="M4 9l1-5h14l1 5M4 9v11h16V9M4 9h16"/>',
  globe: '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
  rocket: '<path d="M5 19c0-3 2-4 3-5l-3-3c2-5 6-8 14-8 0 8-3 12-8 14l-3-3c-1 1-2 3-3 5z"/>',
  back: '<path d="M15 5l-7 7 7 7"/>',
  refresh: '<path d="M20 11a8 8 0 1 0-2 6M20 5v6h-6"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  lock: '<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  check: '<path d="M5 12.5l4.5 4.5L19 7"/>',
};
const svg = (k, n = 22, extra = '') => `<svg class="gd-i" width="${n}" height="${n}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"${extra}>${I[k]}</svg>`;

const phone = (label, inner, cls = '') => `<div class="gd-phone ${cls}" role="img" aria-label="${label}"><div class="gd-scr"><div class="gd-sb"><span>9:41</span><span class="gd-sbr"><i></i><i></i><i></i></span></div>${inner}</div></div>`;
const pin = (n) => `<span class="gd-pin" aria-hidden="true">${n}</span>`;
const tile = (ico, label, hl) => `<div class="gd-tile${hl ? ' gd-hl' : ''}">${svg(ico, 24)}<span>${label}</span>${hl ? pin(1) : ''}</div>`;

// 1 · Profil › Mon espace
const sProfile = phone('Écran Profil de l\'application : la section Mon espace avec la tuile Publicité', `
 <div class="gd-bar"><b>Profil</b></div>
 <div class="gd-me"><span class="gd-av">K</span><span><b>Ton nom</b><small>0 abonnés · 0 j'aime</small></span></div>
 <div class="gd-sec">Mon espace</div>
 <div class="gd-tiles">${tile('user', 'Mes infos')}${tile('wallet', 'Mon portefeuille')}${tile('card', 'Abonnement')}${tile('mark', 'Favoris')}${tile('chan', 'Canaux')}${tile('shop', 'Entreprise')}${tile('globe', 'Publicité', true)}${tile('rocket', 'Booster mon profil')}</div>`);

// 2 · Mes publicités, icône portefeuille
const sAds = phone('Écran Mes publicités avec l\'icône portefeuille en haut à droite', `
 <div class="gd-bar gd-bar2"><span class="gd-bk">${svg('back', 20)}</span><b>Mes publicités</b><span class="gd-act"><span class="gd-hl gd-ic">${svg('wallet', 20)}${pin(2)}</span><span class="gd-ic">${svg('refresh', 20)}</span></span></div>
 <div class="gd-empty">Aucune publicité pour le moment.</div>
 <div class="gd-fab">${svg('plus', 18)} Nouvelle publicité</div>`);

// 3 · Solde annonceur
const offer = (xof, price, hl) => `<div class="gd-offer${hl ? ' gd-hl' : ''}"><span><b>${xof} FCFA</b><small>de solde annonceur</small></span><span class="gd-btn">${price}</span>${hl ? pin(3) : ''}</div>`;
const walletInner = (hl, store = 'Google Play') => `
 <div class="gd-bar gd-bar2"><span class="gd-bk">${svg('back', 20)}</span><b>Solde annonceur</b><span class="gd-act"><span class="gd-ic">${svg('refresh', 20)}</span></span></div>
 <div class="gd-bal"><small>Mon solde annonceur</small><b>0 FCFA</b></div>
 <div class="gd-note">Recharge ton solde annonceur : il sert à payer tes publicités sur Afrolook Ads.</div>
 <div class="gd-h">Recharger avec ${store}</div>
 ${offer('600', 'Recharger')}${offer('2 400', 'Recharger', hl)}${offer('6 000', 'Recharger')}
 <small class="gd-fine">Le prix à payer est affiché par ${store} au moment du paiement. Il inclut les frais bancaires.</small>`;
const sWallet = phone('Écran Solde annonceur avec les offres de recharge Google Play', walletInner(true));


// 4 · Feuille de paiement Google Play
const sPay = phone('Feuille de paiement Google Play avec le choix de la carte bancaire', `
 ${walletInner(false)}
 <div class="gd-dim gd-dim2"></div>
 <div class="gd-sheet">
  <div class="gd-sh-t"><span class="gd-lg">Afrolook</span><span><b>2 400 FCFA de solde annonceur</b><small>Afrolook · Google Play</small></span></div>
  <div class="gd-pm gd-hl">${svg('card', 22)}<span><b>Visa ····&nbsp;4242</b><small>Carte bancaire</small></span><span class="gd-ck">${svg('check', 16)}</span>${pin(4)}</div>
  <div class="gd-pm gd-pm2">${svg('wallet', 22)}<span><b>Solde Google Play</b><small>Si tu en as</small></span></div>
  <div class="gd-buy">Acheter</div>
  <small class="gd-fine gd-c">${svg('lock', 11)} Paiement sécurisé par Google</small>
 </div>`, 'gd-pay');

// 4 bis · Feuille de paiement App Store (iPhone) avec Apple Pay
const sPayIos = phone('Feuille de paiement de l\'App Store sur iPhone avec Apple Pay', `
 ${walletInner(false, 'l\'App Store')}
 <div class="gd-dim gd-dim2"></div>
 <div class="gd-sheet">
  <div class="gd-sh-t"><span class="gd-lg">Afrolook</span><span><b>2 400 FCFA de solde annonceur</b><small>Afrolook · App Store</small></span></div>
  <div class="gd-pm gd-hl">${svg('wallet', 22)}<span><b>Apple Pay</b><small>Carte enregistrée dans Wallet</small></span><span class="gd-ck">${svg('check', 16)}</span>${pin(4)}</div>
  <div class="gd-pm gd-pm2">${svg('card', 22)}<span><b>Visa ····&nbsp;4242</b><small>Carte du compte Apple</small></span></div>
  <div class="gd-buy">Payer avec Face ID</div>
  <small class="gd-fine gd-c">${svg('lock', 11)} Paiement sécurisé par Apple</small>
 </div>`, 'gd-pay');
const duo = `<div class="gd-duo"><figure>${sPay}<figcaption>Android · Google Play</figcaption></figure><figure>${sPayIos}<figcaption>iPhone · App Store et Apple Pay</figcaption></figure></div>`;

// 5 · Confirmation
const sOk = phone('Message Recharge réussie dans l\'application', `
 <div class="gd-bar gd-bar2"><span class="gd-bk">${svg('back', 20)}</span><b>Solde annonceur</b><span class="gd-act"><span class="gd-ic">${svg('refresh', 20)}</span></span></div>
 <div class="gd-bal"><small>Mon solde annonceur</small><b>2 400 FCFA</b></div>
 <div class="gd-dim gd-dim2"></div>
 <div class="gd-dlg"><b>Recharge réussie</b><p>2 400 FCFA ont été ajoutés à ton solde annonceur.</p><span class="gd-ok gd-hl">OK${pin(5)}</span></div>`);

// 6 · Sur le site
const sSite = `<div class="gd-site" role="img" aria-label="Espace annonceur du site : le solde annonceur affiche 2 400 F"><div class="gd-url"><i></i><i></i><i></i><span>afrolookmedia.com/ads/espace</span></div>
 <div class="gd-sb2"><b>Mon espace annonceur</b><span class="gd-mail">ton-adresse@mail.com</span></div>
 <div class="gd-kpis"><div class="gd-kpi gd-hl"><small>Solde annonceur</small><b>2 400 F</b><em>Recharger</em>${pin(6)}</div><div class="gd-kpi"><small>Campagnes</small><b>0</b><em>Créer ma première</em></div><div class="gd-kpi"><small>Visites</small><b>—</b><em></em></div></div></div>`;

const STEPS = [
  ['Ouvre ton profil', 'Dans l\'application Afrolook, connecte-toi avec <b>le même compte que sur le site</b> : la même adresse e-mail. Ouvre ton <b>Profil</b>, descends jusqu\'à <b>Mon espace</b> et touche la tuile <b>Publicité</b>.', sProfile],
  ['Touche l\'icône portefeuille', 'Tu arrives sur <b>Mes publicités</b>. En haut à droite, touche l\'icône <b>portefeuille</b> : elle ouvre ton <b>Solde annonceur</b>.', sAds],
  ['Choisis ton montant', 'Dans <b>Recharger avec Google Play</b>, touche <b>Recharger</b> à côté du montant que tu veux ajouter à ton solde annonceur. Sur iPhone, l\'écran est le même : il s\'appelle <b>Recharger avec l\'App Store</b>.', sWallet],
  ['Paie avec ta carte ou Apple Pay', 'La boutique ouvre sa fenêtre de paiement et te montre le prix final à payer avant que tu confirmes ; il inclut les frais bancaires. <b>Sur Android</b>, choisis ta <b>carte bancaire</b> (ou ton solde Google Play), puis touche <b>Acheter</b>. <b>Sur iPhone</b>, tu peux payer avec <b>Apple Pay</b> ou avec la carte de ton compte Apple, et tu confirmes avec Face ID, Touch ID ou ton code. Si tu n\'as pas encore de moyen de paiement enregistré, la boutique te demande de l\'ajouter.', duo],
  ['Le solde est ajouté', 'Un message <b>Recharge réussie</b> confirme le montant. Ton solde annonceur est mis à jour tout de suite.', sOk],
  ['Retrouve-le sur le site', 'Connecte-toi à ton espace annonceur sur le site avec le même compte Google : ton solde est le même. Tu peux lancer ta campagne et la payer avec.', sSite],
];

export function adsRechargeGuidePage() {
  return `${adsSubnav('espace')}<section class="adsp"><div class="wrap doc gd">
 <span class="kicker">Afrolook Ads · Annonceurs</span>
 <h1 class="h2" style="margin-top:6px">Recharger mon solde annonceur par carte, depuis l'application</h1>
 <p class="sub">Le paiement par carte n'est plus proposé sur le site. Tu peux recharger ton solde annonceur avec ta <b>carte bancaire</b> depuis l'application : sur Android avec Google Play, sur iPhone avec l'App Store et <b>Apple Pay</b>, en six étapes. Ton solde est le même sur l'application et sur le site.</p>
 <div class="gd-facts">
  <div><b>Le même compte</b><span>Connecte-toi à l'application avec la même adresse e-mail que sur le site : c'est ce qui relie ton solde.</span></div>
  <div><b>Android et iPhone</b><span>Sur Android le paiement passe par Google Play (carte bancaire). Sur iPhone il passe par l'App Store : Apple Pay ou carte. Sans l'application, le Mobile Money reste disponible sur le site.</span></div>
  <div><b>Un solde à part</b><span>Ce solde sert uniquement à payer tes publicités. Il est séparé du portefeuille de pièces et de gains de l'application.</span></div>
 </div>
 <ol class="gd-steps">${STEPS.map(([t, p, vis], i) => `<li class="gd-step${i % 2 ? ' gd-rev' : ''}"><div class="gd-tx"><span class="gd-n">${i + 1}</span><h2>${t}</h2><p>${p}</p></div><div class="gd-vis">${vis}</div></li>`).join('')}</ol>
 <p class="adnote">Les écrans ci-dessus sont des reproductions de l'application ; le prix à payer est celui que la boutique affiche dans ton pays, au moment de payer.</p>
 <div class="gd-end"><a class="btn btn-primary adbig" href="/ads/espace/">Aller à mon espace annonceur</a><a class="btn adghost adbig" href="https://play.google.com/store/apps/details?id=com.afrotok.afrotok" rel="noopener">Application Android</a><a class="btn adghost adbig" href="https://apps.apple.com/app/id6811423047" rel="noopener">Application iPhone</a></div>
 <h2 class="h2" style="font-size:22px;margin-top:30px">Questions fréquentes</h2>
 <div class="gd-faq">
  <details><summary>Je ne vois pas l'icône portefeuille.</summary><p>Mets l'application à jour depuis Google Play ou l'App Store : l'écran Solde annonceur est dans les versions récentes. Vérifie aussi que tu es connecté à ton compte.</p></details>
  <details><summary>Mon solde n'a pas changé sur le site.</summary><p>Vérifie que tu es connecté avec la même adresse e-mail dans l'application et sur le site, puis recharge la page de ton espace annonceur. Si le paiement est passé mais que le solde reste à zéro, écris-nous sur WhatsApp avec l'e-mail de ton compte.</p></details>
  <details><summary>Puis-je retirer ou convertir ce solde ?</summary><p>Non. Le solde annonceur sert à payer des campagnes. Si une annonce est refusée, le budget non dépensé revient sur ce solde.</p></details>
  <details><summary>Je n'ai pas l'application.</summary><p>Tu peux recharger par Mobile Money depuis ton espace annonceur sur le site, avec le même solde.</p></details>
 </div>
</div></section>`;
}
