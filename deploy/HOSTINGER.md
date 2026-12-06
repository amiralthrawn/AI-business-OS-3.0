# Déployer sur le VPS Hostinger (Coolify), sans nom de domaine

Render reste allumé pendant toute cette procédure. On ne l'éteint qu'à la fin.
`IP` = l'adresse IPv4 du VPS (hPanel > VPS > Aperçu).

## 1. Ouvrir Coolify
1. Ouvrez Coolify depuis hPanel > VPS > Gérer (en général `http://IP:8000`). Créez le compte administrateur au premier accès.
2. Dans hPanel > VPS > Pare-feu, ouvrez les ports **3000** (logiciel) et **8001** (API).

> Coolify occupe souvent le port 8000, donc l'API est publiée sur le port **8001** par `docker-compose.yml`.

## 2. Créer la ressource
1. Coolify > Projects > New > **Docker Compose** > source GitHub (dépôt `ai-business-os-3.0`, branche `main` une fois la PR fusionnée).
2. Onglet **Environment variables**, renseignez :

| Variable | Valeur |
| --- | --- |
| `POSTGRES_PASSWORD` | un mot de passe long, généré (gestionnaire de mots de passe) |
| `AUTH_SECRET_KEY` | `python -c "import secrets; print(secrets.token_urlsafe(48))"` |
| `WEB_URL` | `http://IP:3000` |
| `API_URL` | `http://IP:8001` |
| `OPENROUTER_API_KEY`, `GEMINI_API_KEY`, `PERPLEXITY_API_KEY`, `BROWSERBASE_API_KEY`, `BROWSERBASE_PROJECT_ID` | copiés depuis Render |

Les clés Google et Microsoft (connexion Gmail/Outlook) exigent une adresse HTTPS : elles s'activeront quand le nom de domaine sera branché.

3. **Deploy.** La première construction prend quelques minutes. Les migrations de base s'exécutent seules.

## 3. Transférer les données de Render
1. Render > base `aibos3-db` > Connection : copiez l'URL externe.
2. Sur le VPS (SSH) :
   ```
   pg_dump "URL_EXTERNE_RENDER" --no-owner --no-acl | gzip > render.sql.gz
   ```
3. Arrêtez l'API le temps de l'import (Coolify > api > Stop), puis :
   ```
   DB=$(docker ps --filter ancestor=postgres:16 --format '{{.Names}}' | head -n1)
   docker exec $DB psql -U aibos3 -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;" aibos3
   gunzip -c render.sql.gz | docker exec -i $DB psql -U aibos3 aibos3
   ```
4. Redémarrez l'API.

## 4. Tester
Ouvrez `http://IP:3000`, connectez-vous avec un des deux comptes autorisés, vérifiez : accueil, import d'un fichier, agents, navigateur IA.

## 5. Sauvegardes
Copiez `deploy/backup-db.sh` vers `/opt/aibos/` sur le VPS, rendez-le exécutable, puis `crontab -e` :
```
0 3 * * * /opt/aibos/backup-db.sh
```
Récupérez régulièrement le dossier `/opt/aibos/backups` hors du serveur : une panne du VPS emporterait aussi les sauvegardes locales. Hostinger ajoute une sauvegarde hebdomadaire gratuite.

## 6. Plus tard : domaine et HTTPS
Quand le domaine existe : enregistrements A `app` et `api` vers `IP`, domaines renseignés dans Coolify (certificats HTTPS automatiques), puis `WEB_URL` / `API_URL` passés en `https://…`, redéploiement, et ajout des clés Google/Microsoft avec les nouvelles adresses de redirection.

Sans HTTPS, les mots de passe circulent en clair : **à ne pas utiliser avec de vrais clients** tant que le domaine n'est pas branché. Les données de la base Render ne doivent être transférées qu'en connaissance de cette limite.
