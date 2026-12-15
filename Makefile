
init: check
	@./scripts/init.sh
	@./scripts/up.sh
	@./scripts/provision.sh

box:
	@./scripts/box.sh

up:
	@./scripts/up.sh

provision:
	@./scripts/provision.sh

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

.PHONY: init up provision check ssh down reset copy box
