# Créer des pages pour PhoneBox

[English](creating-pages.md) | **Français**

Notes prises en construisant la page Proxmox, vérifiées avec PhoneBox 0.13.0.

## Choisir la solution la plus simple

1. **Un widget intégré** fait peut-être déjà le travail. La liste complète, avec tailles et options, est à l'adresse `http://127.0.0.1:8765/api/catalog` sur l'ordinateur où tourne PhoneBox.
2. **Une valeur, une jauge ou une liste :** le widget « Pushed value » (`push`) et un petit script.
3. **Plusieurs données mises en forme :** le widget « Custom HTML » (`html`) et un script.

## Fichier de page

```json
{"phonebox":"pages","version":1,"pages":[{"title":"Ma page","icon":"📊","widgets":[
  {"type":"clock","x":0,"y":0,"w":6,"h":4},
  {"type":"push","x":6,"y":0,"w":6,"h":4,"options":{"key":"temperature","title":"Bureau"}}
]}]}
```

La grille a 12 colonnes et 6 lignes. Une page peut aller jusqu'à 18 lignes, mais un téléphone n'affiche pas celles après la sixième. Les widgets ne doivent pas se chevaucher, et les types inconnus sont retirés à l'import.

## Import : deux questions, deux réponses différentes

| Question | Réponse |
|---|---|
| Le fichier contient un widget qui exécute du code | **OK** si vous faites confiance au fichier, sinon le widget arrive vide |
| Remplacer toutes les pages actuelles ? | **Annuler** pour ajouter la page. **OK supprime vos pages actuelles** |

Puis **enregistrez**.

## Envoyer des données

```sh
curl -X POST "http://127.0.0.1:8765/api/push/temperature?ttl=90" -H "Content-Type: application/json" -d '{"value":21.5,"unit":"°C","level":"ok"}'
```

- Mettez toujours un `ttl`, environ trois fois l'intervalle entre deux envois. Si le script s'arrête, la valeur disparaît au lieu de paraître à jour.
- Une valeur peut faire jusqu'à 64 Ko. Aucune clé n'est nécessaire depuis le même ordinateur.

## Widget HTML personnalisé

```html
<div id="v"></div>
<script>
phonebox.on('push', function (m) {
  var d = m && m.temperature && m.temperature.data;
  document.getElementById('v').textContent = d ? d.value + ' °C' : 'Pas de données';
});
</script>
```

- Le widget tourne dans un cadre isolé. Laissez un script de l'ordinateur interroger vos services, et gardez le widget pour l'affichage.
- La fonction est aussi appelée quand d'autres valeurs changent : comparez avant de redessiner.
- Insérez les textes avec `textContent`, jamais `innerHTML`.
- Les vieux appareils ont un moteur web ancien : gardez un JavaScript simple.

## Pièges à éviter

- **Un message d'erreur brut peut révéler un jeton.** PowerShell recopie un en-tête `Authorization` invalide dans son erreur, jeton compris. N'affichez que le code HTTP.
- **Aucun secret dans une page.** Les fichiers de page s'exportent et se partagent. Gardez le jeton sur l'ordinateur, chiffré, avec un compte en lecture seule.
- **Ne désactivez pas la vérification des certificats** pour un certificat auto-signé : comparez son empreinte.
- **Montrez les pannes.** Testez un serveur éteint, l'absence de données et les longues listes, pas seulement le cas normal.
