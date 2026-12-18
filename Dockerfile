# Image de base : WordPress officiel, version fixe
FROM wordpress:7.2

LABEL maintainer="Josué Houessou" \
      description="WordPress pour le TP Docker EPSI"

# Vérifie toutes les 30 s que WordPress répond.
# Le conteneur passe "unhealthy" après 3 échecs consécutifs.
# start-period laisse 30 s au démarrage avant de compter les échecs.
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fs http://localhost/ > /dev/null || exit 1