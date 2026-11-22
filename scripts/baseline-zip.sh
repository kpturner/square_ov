zip -r /tmp/square_ov-baseline.zip . \
  -x 'node_modules/*' \
     '.git/*' \
     '.nuxt/*' \
     '.output/*' \
     '.data/*' \
     'dist/*' \
     'coverage/*' \
     'server/generated/*' \
     '.env' '.env.*' \
     '*.log' \
     '.DS_Store'

open /tmp