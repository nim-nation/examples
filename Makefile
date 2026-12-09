.PHONY: bootstrap pin build test dist

APP ?= inertia-live

bootstrap:
	sh bootstrap.sh

pin:
	sh bootstrap.sh --pin

build: bootstrap
	mkdir -p bin
	root=$$(pwd); \
	for dir in apps/*/; do \
	  app=$$(basename $$dir); \
	  (cd apps/$$app && nimony c -d:release -o:$$root/bin/$$app src/main.nim) || exit 1; \
	done

test:
	sh tests/inertia_extras.sh
	sh tests/helm_session.sh

dist:
	sh scripts/package.sh $(APP)
