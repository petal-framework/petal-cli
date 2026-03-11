package codegen;

import parser.AST;
import parser.PetalParser;

/**
  Generates Haxe source code from a parsed Petal component AST.
**/
class Codegen {
	var component: ParsedComponent;
	var className: String;
	var fileName: String;
	var output: StringBuf;

	/**
	  Creates a new codegen instance for the given component.

	  @param component The parsed component AST.
	  @param className The name of the Haxe class to generate.
	**/
	public function new(component: ParsedComponent, className: String) {
		this.component = component;
		this.className = className;
		this.fileName = className + ".petal";
		this.output = new StringBuf();
	}

	/**
	  Generates the Haxe source code for the component.

	  @return The generated Haxe source code.
	**/
	public function generate(): String {
		output.add('import petal.VNode;\n\n');
		
		output.add('class $className extends petal.Component {\n');
		
		if (component.script != null) {
			output.add('#line ${component.scriptLine + 1}\n');
			output.add(component.script);
			output.add("\n");
		}
		
		generateRender();
		
		output.add("}\n");
		return output.toString();
	}

	function generateRender() {
		output.add("\n\toverride function render(): VNode {\n");
		output.add("\t\treturn ");
		
		if (component.template.length == 1) {
			generateNode(component.template[0], 2);
		} else {
			output.add("Fragment([\n");
			for (i in 0...component.template.length) {
				generateNode(component.template[i], 3);
				if (i < component.template.length - 1) output.add(",");
				output.add("\n");
			}
			output.add("\t\t])");
		}

		output.add(";\n\t}\n");
	}

	function generateNode(node: Node, indent: Int) {
		var tabs = "";
		for (i in 0...indent) tabs += "\t";

		var pos = getNodePos(node);
		output.add('#line ${pos.line}\n$tabs');

		switch (node) {
			case Element(tag, attributes, children, _):
				var isComp = tag.charAt(0) == tag.charAt(0).toUpperCase();
				if (isComp) {
					output.add('ComponentNode($tag, ');
				} else {
					output.add('h("$tag", ');
				}
				
				var scopedAttrs = attributes.copy();
				scopedAttrs.push(Static("data-p", className, { file: pos.file, line: pos.line, column: pos.column }));
				
				generateAttributes(scopedAttrs, tabs);
				output.add(", [");
				
				if (children.length > 0) {
					output.add("\n");
					for (i in 0...children.length) {
						generateNode(children[i], indent + 1);
						if (i < children.length - 1) output.add(",");
						output.add("\n");
					}
					output.add(tabs);
				}
				output.add("])");

			case Text(content, _):
				var escaped = StringTools.replace(content, "\"", "\\\"");
				escaped = StringTools.replace(escaped, "\n", "\\n");
				output.add('Text("$escaped")');

			case Interpolation(expr, _):
				output.add('Text(() -> $expr)');

			case If(condition, thenBranch, elseBranch, _):
				output.add('Fragment(() -> { \n');
				output.add('$tabs\tvar cond = $condition;\n');
				output.add('$tabs\treturn { key: cond, nodes: () -> cond ? [');
				for (i in 0...thenBranch.length) {
					generateNode(thenBranch[i], indent + 2);
					if (i < thenBranch.length - 1) output.add(",");
				}
				output.add('\n$tabs\t\t] : [');
				if (elseBranch != null) {
					for (i in 0...elseBranch.length) {
						generateNode(elseBranch[i], indent + 2);
						if (i < elseBranch.length - 1) output.add(",");
					}
				}
				output.add(']\n$tabs\t};\n$tabs})');

			case For(item, list, body, _):
				output.add('Fragment(() -> { \n');
				output.add('$tabs\tvar items = $list;\n');
				output.add('$tabs\treturn { key: items, nodes: () -> [for ($item in items) ');
				if (body.length == 1) {
					generateNode(body[0], indent + 2);
				} else {
					output.add("Fragment([");
					for (i in 0...body.length) {
						generateNode(body[i], indent + 3);
						if (i < body.length - 1) output.add(",");
					}
					output.add("])");
				}
				output.add('] };\n$tabs})');

			case Slot(name, _):
				var slotName = name != null ? '"$name"' : "null";
				output.add('h("slot", { name: $slotName }, [])');
		}
	}

	function generateAttributes(attributes: Array<Attribute>, tabs: String) {
		if (attributes.length == 0) {
			output.add("{}");
			return;
		}
		output.add("{ ");
		var first = true;
		for (attr in attributes) {
			if (!first) output.add(", ");
			
			var pos = getAttrPos(attr);
			if (pos.line > 0) {
				output.add('\n$tabs\t#line ${pos.line}\n$tabs\t');
			}

			switch (attr) {
				case Static(name, value, _):
					output.add('"$name": "$value"');
				case Dynamic(name, expr, _):
					output.add('"$name": () -> $expr');
				case Event(name, expr, _):
					if (StringTools.startsWith(StringTools.trim(expr), "function") || StringTools.contains(expr, "->")) {
						output.add('"on:$name": $expr');
					} else {
						output.add('"on:$name": () -> $expr');
					}
			}
			first = false;
		}
		output.add(" }");
	}

	function getNodePos(node: Node): Position {
		return switch (node) {
			case Element(_, _, _, pos): pos;
			case Text(_, pos): pos;
			case Interpolation(_, pos): pos;
			case If(_, _, _, pos): pos;
			case For(_, _, _, pos): pos;
			case Slot(_, pos): pos;
		};
	}

	function getAttrPos(attr: Attribute): Position {
		return switch (attr) {
			case Static(_, _, pos): pos;
			case Dynamic(_, _, pos): pos;
			case Event(_, _, pos): pos;
		};
	}
}
