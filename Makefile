# Usage: make plan ENV=dev   |   make apply ENV=prod
ENV   ?= dev
STACK := stacks/ecs_app
TF    ?= terraform
VARS  := -var-file=../../envs/base.tfvars -var-file=../../envs/$(ENV)/terraform.tfvars

.PHONY: init plan apply destroy fmt validate

init:
	$(TF) -chdir=$(STACK) init -reconfigure -backend-config=../../envs/$(ENV)/backend.hcl

plan: init
	$(TF) -chdir=$(STACK) plan $(VARS) -out=$(ENV).tfplan

apply:
	$(TF) -chdir=$(STACK) apply $(ENV).tfplan

destroy: init
	$(TF) -chdir=$(STACK) destroy $(VARS)

fmt:
	$(TF) fmt -recursive

validate:
	$(TF) -chdir=$(STACK) init -backend=false -input=false >/dev/null
	$(TF) -chdir=$(STACK) validate
