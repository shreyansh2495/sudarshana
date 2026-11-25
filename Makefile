.PHONY: setup chat serve test download

setup:
	./setup.sh

chat:
	./scripts/chat.sh

serve:
	./scripts/serve.sh

test:
	./scripts/smoke-test.sh

download:
	./scripts/download-model.sh $(QUANT)
