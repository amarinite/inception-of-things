
init: check
	@./scripts/up.sh

up:
	@./scripts/up.sh

check:
	@./scripts/check.sh

ssh:
	@./scripts/ssh.sh

down:
	@./scripts/down.sh

.PHONY: up check ssh down
