
init: check
	@./scripts/init.sh
	@./scripts/up.sh
	@./scripts/copy.sh

up:
	@./scripts/up.sh

check:
	@./scripts/check.sh

ssh:
	@./scripts/ssh.sh

copy:
	@./scripts/copy.sh

down:
	@./scripts/down.sh

reset:
	@./scripts/reset.sh

.PHONY: init up check ssh down reset
