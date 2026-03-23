#!/bin/sh
SIGNAL_PORT=${SIGNALING_PORT:-49100}
WEB_PORT=${WEB_PORT:-80}

if [ "$SIGNAL_PORT" != "49100" ]; then
  find /usr/share/nginx/html/assets -name "*.js" -exec sed -i "s/signalingPort:49100/signalingPort:${SIGNAL_PORT}/g" {} \;
fi

if [ "$WEB_PORT" != "80" ]; then
  sed -i "s/listen\s*80\b/listen ${WEB_PORT}/g" /etc/nginx/conf.d/default.conf
fi

exec nginx -g "daemon off;"
