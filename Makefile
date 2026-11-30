.PHONY: help fabric-demo
help:
	@echo "fabric-demo : create the FABulous demo project in fabric/demo"
fabric-demo:
	cd fabric && FABulous create-project demo
