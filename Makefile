VERSION ?= 0.3.0
REGISTRY ?= ghcr.io/imsmith
IMAGE := $(REGISTRY)/llmagent

.PHONY: build test test-ex test-tcl spec lint-md docs release docker-build docker-push docker-run clean

build:
	mix deps.get && mix compile

test: test-ex test-tcl spec

test-ex:
	mix test

# Discovery shims are Tcl and are tested with tcltest, not ExUnit.
test-tcl:
	tclsh test/tcl/bin_watch_test.tcl
	tclsh test/tcl/avahi_llama_test.tcl
	tclsh test/tcl/mdlint_test.tcl
	tclsh test/tcl/spec_validator_suite.tcl
	tclsh test/tcl/spec_stack_test.tcl
	tclsh test/tcl/docs_test.tcl

# House markdown rules; see scripts/mdlint.tcl.
lint-md:
	tclsh scripts/mdlint.tcl README.md docs/TRYIT.md guides/factory.md "arch/Remaining gaps, roughly ordered by impact.md" arch/mrd.md arch/prd.md ISSUES.md docs/superpowers/specs/2026-11-26-retroactive-mrd-prd-design.md docs/superpowers/specs/2026-11-26-spec-stack-design.md docs/superpowers/specs/2026-11-26-diagram-refresh-design.md docs/superpowers/plans/2026-11-29-diagram-refresh.md docs/superpowers/specs/2026-11-30-docs-refresh-design.md docs/superpowers/plans/2026-11-30-docs-refresh.md

# The spec stack under arch/: manifest, YANG, cpn-spec, Gherkin, traceability. See spec-validator/README.md.
spec:
	tclsh spec-validator/bin/sv validate --manifest arch/spec-manifest.tcl --basedir . --pass manifest --pass parse --pass consistency --pass coverage

release:
	MIX_ENV=prod mix release llmagent

docker-build:
	docker build -t $(IMAGE):$(VERSION) -t $(IMAGE):latest .

docker-push:
	docker push $(IMAGE):$(VERSION)
	docker push $(IMAGE):latest

docker-run:
	docker run --rm -e LLMAGENT_API_HOST=$(LLMAGENT_API_HOST) $(IMAGE):$(VERSION)

clean:
	rm -rf _build deps

# ex_doc into doc/. Warnings fail the build so a dangling reference is caught.
docs:
	mix docs --warnings-as-errors
