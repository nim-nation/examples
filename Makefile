.PHONY: bootstrap pin build test

bootstrap:
	sh bootstrap.sh

pin:
	sh bootstrap.sh --pin

build: bootstrap
	mkdir -p bin
	root=$$(pwd); \
	for app in helm-app inertia-live inertia-session; do \
	  (cd apps/$$app && nimony c -d:release -o:$$root/bin/$$app src/main.nim) || exit 1; \
	done

test:
	sh tests/inertia_extras.sh
	sh tests/helm_session.sh
