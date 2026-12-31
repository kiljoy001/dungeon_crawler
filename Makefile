EMUROOT ?= /home/scott/Repo/limbo-caldav/.ref/infernode-bin
ROOT := build/root
LIMBO := $(EMUROOT)/limbo
MODULES := rng vtab rules data battle explore material room view creature trail loot save input draw9 icons keepers ui screen game flow dialog battleui rumor spice history pub lore folk event
TESTS := spice_test rng_test vtab_test rules_test data_test battle_test explore_test material_test room_test view_test creature_test trail_test loot_test save_test input_test draw9_test ui_test screen_test game_test flow_test content_test app_test dialog_test battleui_test rumor_test talk_test trail_return_test history_test dungeon_test town_test keepers_test pub_test lore_test folk_test event_test
PRECIOUS := $(MODULES:%=$(ROOT)/module/%.m) $(TESTS:%=$(ROOT)/t/%.b)

# The same source for a 32-bit machine (the C Dis VM in a browser): dis32
LIMBO32 ?= /home/scott/Repo/purgatorio/Linux/386/bin/limbo
MODULE32 ?= /home/scott/Repo/purgatorio/module

.PHONY: all check soak root dis dis32 clean FORCE
.SECONDARY: $(PRECIOUS)

all: check

check: root dis app
	@mkdir -p build
	@cp -a module/. $(ROOT)/module/
	@cp -a t/. $(ROOT)/t/
	@cp -a data/. $(ROOT)/data/
	@rm -f $(ROOT)/t/*.dis
	@$(ROOT)/emu -r "$(CURDIR)/$(ROOT)" /dis/sh.dis -c \
		'cd /t; /dis/limbtest.dis -c -v .' >build/test.log 2>&1 || true
	@cat build/test.log
	@grep -q '^PASS: ' build/test.log

# The game played by itself; see t/soak.sh
FIRST ?= 1
SEEDS ?= 16
ACTIONS ?= 20000

soak: root dis app
	@cp -a data/. $(ROOT)/data/
	@sh t/soak.sh $(FIRST) $(SEEDS) $(ACTIONS)

root: $(ROOT)/.stamp

$(ROOT)/.stamp:
	rm -rf $(ROOT)
	mkdir -p build
	cp -a $(EMUROOT) $(ROOT)
	chmod -R u+w $(ROOT)
	mkdir -p $(ROOT)/dis/lib/vault $(ROOT)/dis/vault $(ROOT)/t $(ROOT)/data
	touch $@

$(ROOT)/module/%.m: module/%.m $(ROOT)/.stamp
	cp $< $@

dis: $(MODULES:%=$(ROOT)/dis/lib/vault/%.dis)

$(ROOT)/dis/lib/vault/%.dis: appl/lib/%.b $(ROOT)/module/%.m FORCE
	$(LIMBO) -I module -I $(EMUROOT)/module -o $@ $<

$(ROOT)/t/%.b: t/%.b $(ROOT)/.stamp
	cp $< $@

app: root dis
	mkdir -p $(ROOT)/dis/vault
	$(LIMBO) -I module -I $(EMUROOT)/module -o $(ROOT)/dis/vault/vaultfall.dis appl/cmd/vaultfall.b

dis32:
	@mkdir -p build/dis32/lib
	@for m in $(MODULES); do \
		$(LIMBO32) -I module -I $(MODULE32) -o build/dis32/lib/$$m.dis appl/lib/$$m.b || exit 1; done
	$(LIMBO32) -I module -I $(MODULE32) -o build/dis32/vaultfall.dis appl/cmd/vaultfall.b

FORCE:

clean:
	rm -rf build
