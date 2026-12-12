
init: check
	@./scripts/init.sh
	@./scripts/up.sh

box:
	@./scripts/box.sh

up:
	@./scripts/up.sh

check:
	@./scripts/check.sh

ssh:
	@./scripts/ssh.sh

copy:
	@./scripts/copy.sh

box:
	@./scripts/box.sh
	
down:
	@./scripts/down.sh

reset:
	@./scripts/reset.sh

.PHONY: init up check ssh down reset copy box
