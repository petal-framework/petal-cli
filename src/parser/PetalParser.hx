package parser;

import parser.AST;

/**
  Represents the result of parsing a Petal component.
**/
typedef ParsedComponent = {
	/** The raw content of the <script> block. **/
	var script: Null<String>;
	/** The starting line number of the <script> block in the source file. **/
	var scriptLine: Int;
	/** The raw content of the <style> block. **/
	var style: Null<String>;
	/** The starting line number of the <style> block in the source file. **/
	var styleLine: Int;
	/** The root nodes of the component's template. **/
	var template: Array<Node>;
}

/**
  A recursive descent parser for .petal files.
**/
class PetalParser {
	var input: String;
	var pos: Int = 0;
	var line: Int = 1;
	var col: Int = 1;
	var file: String;

	/**
	  Creates a new parser instance.

	  @param input The source string to parse.
	  @param file  The file path (used for position tracking).
	**/
	public function new(input: String, file: String) {
		this.input = input;
		this.file = file;
	}

	/**
	  Parses a Petal component from a source string.

	  @param content The source string.
	  @param file    The file path.
	  @return The parsed component AST and metadata.
	**/
	public static function parse(content: String, file: String): ParsedComponent {
		var parser = new PetalParser(content, file);
		return parser.parseComponent();
	}

	function parseComponent(): ParsedComponent {
		var script: Null<String> = null;
		var scriptLine: Int = 1;
		var style: Null<String> = null;
		var styleLine: Int = 1;
		var nodes: Array<Node> = [];

		while (!isEof()) {
			if (peek() == "<") {
				if (peek(1) == "s" && peek(2) == "c" && peek(3) == "r" && peek(4) == "i" && peek(5) == "p" && peek(6) == "t" && (peek(7) == ">" || peek(7) == " ")) {
					scriptLine = line;
					script = parseBlock("script");
				} else if (peek(1) == "s" && peek(2) == "t" && peek(3) == "y" && peek(4) == "l" && peek(5) == "e" && (peek(6) == ">" || peek(6) == " ")) {
					styleLine = line;
					style = parseBlock("style");
				} else {
					nodes.push(parseNode());
				}
			} else {
				var node = parseNode();
				if (node != null) nodes.push(node);
			}
		}

		return {
			script: script,
			scriptLine: scriptLine,
			style: style,
			styleLine: styleLine,
			template: nodes
		};
	}

	function parseBlock(tag: String): String {
		consume("<");
		consume(tag);
		while (peek() != ">" && !isEof()) {
			advance();
		}
		consume(">");

		var start = pos;
		var closeTag = '</$tag>';
		while (!isEof()) {
			if (peek() == "<" && peek(1) == "/" && input.substring(pos + 2, pos + 2 + tag.length).toLowerCase() == tag) {
				break;
			}
			advance();
		}
		var content = input.substring(start, pos);
		
		consume("</");
		consume(tag);
		consume(">");
		
		return StringTools.trim(content);
	}

	function parseNode(): Node {
		if (peek() == "<") {
			if (peek(1) == "/") {
				return null;
			}
			return parseElement();
		} else if (peek() == "{" && peek(1) == "#") {
			return parseDirective();
		} else if (peek() == "{") {
			return parseInterpolation();
		} else {
			return parseText();
		}
	}

	function parseElement(): Node {
		var startPos = getPos();
		consume("<");
		var tag = parseTagName();
		var attributes = parseAttributes();
		
		if (peek() == "/" && peek(1) == ">") {
			consume("/>");
			if (tag == "slot") {
				var name = null;
				for (attr in attributes) {
					switch (attr) {
						case Static("name", value, _): name = value;
						case _:
					}
				}
				return Slot(name, startPos);
			}
			return Element(tag, attributes, [], startPos);
		}
		
		consume(">");
		
		var children: Array<Node> = [];
		while (!isEof()) {
			if (peek() == "<" && peek(1) == "/") {
				if (input.substring(pos + 2, pos + 2 + tag.length) == tag) {
					break;
				}
			}
			var child = parseNode();
			if (child != null) children.push(child);
		}
		
		consume("</");
		consume(tag);
		consume(">");
		
		if (tag == "slot") {
			var name = null;
			for (attr in attributes) {
				switch (attr) {
					case Static("name", value, _): name = value;
					case _:
				}
			}
			return Slot(name, startPos);
		}
		
		return Element(tag, attributes, children, startPos);
	}

	function parseTagName(): String {
		var start = pos;
		while (!isEof() && isAlphaNumeric(peek())) {
			advance();
		}
		return input.substring(start, pos);
	}

	function parseAttributes(): Array<Attribute> {
		var attrs = [];
		while (!isEof() && peek() != ">" && !(peek() == "/" && peek(1) == ">")) {
			skipWhitespace();
			if (peek() == ">" || (peek() == "/" && peek(1) == ">")) break;
			attrs.push(parseAttribute());
			skipWhitespace();
		}
		return attrs;
	}

	function parseAttribute(): Attribute {
		var startPos = getPos();
		var name = "";
		while (!isEof() && peek() != "=" && !isWhitespace(peek()) && peek() != ">" && !(peek() == "/" && peek(1) == ">")) {
			name += advance();
		}
		
		if (peek() == "=") {
			consume("=");
			skipWhitespace();
			if (peek() == "{") {
				var expr = parseExpression();
				if (StringTools.startsWith(name, "on:")) {
					return Event(name.substring(3), expr, startPos);
				}
				return Dynamic(name, expr, startPos);
			} else if (peek() == "\"" || peek() == "'") {
				var quote = advance();
				var value = "";
				var hasInterpolation = false;
				while (!isEof() && peek() != quote) {
					if (peek() == "{") hasInterpolation = true;
					value += advance();
				}
				consume(quote);
				if (hasInterpolation) {
					return Dynamic(name, transformAttributeInterpolation(value), startPos);
				}
				return Static(name, value, startPos);
			} else {
				return Static(name, "", startPos);
			}
		}
		
		return Static(name, "true", startPos);
	}

	function parseDirective(): Node {
		var startPos = getPos();
		consume("{#");
		var type = "";
		while (!isEof() && isAlphaNumeric(peek())) {
			type += advance();
		}
		skipWhitespace();
		
		if (type == "if") {
			var condition = parseUntilChar("}");
			consume("}");
			var thenBranch = [];
			var elseBranch = null;
			
			while (!isEof()) {
				if (peek() == "{" && peek(1) == ":" && input.substring(pos + 2, pos + 2 + 4) == "else") {
					consume("{:else}");
					elseBranch = [];
					while (!isEof()) {
						if (peek() == "{" && peek(1) == "/" && input.substring(pos + 2, pos + 2 + 2) == "if") {
							break;
						}
						var child = parseNode();
						if (child != null) elseBranch.push(child);
					}
					break;
				}
				if (peek() == "{" && peek(1) == "/" && input.substring(pos + 2, pos + 2 + 2) == "if") {
					break;
				}
				var child = parseNode();
				if (child != null) thenBranch.push(child);
			}
			consume("{/if}");
			return If(condition, thenBranch, elseBranch, startPos);
		} else if (type == "for") {
			var content = parseUntilChar("}");
			consume("}");
			var parts = StringTools.trim(content).split(" in ");
			var item = StringTools.trim(parts[0]);
			var list = StringTools.trim(parts[1]);
			
			var body = [];
			while (!isEof()) {
				if (peek() == "{" && peek(1) == "/" && input.substring(pos + 2, pos + 2 + 3) == "for") {
					break;
				}
				var child = parseNode();
				if (child != null) body.push(child);
			}
			consume("{/for}");
			return For(item, list, body, startPos);
		}
		
		return null;
	}

	function parseInterpolation(): Node {
		var startPos = getPos();
		var expr = parseExpression();
		return Interpolation(expr, startPos);
	}

	function parseText(): Node {
		var startPos = getPos();
		var content = "";
		while (!isEof()) {
			if (peek() == "{" || peek() == "<") break;
			content += advance();
		}
		return Text(content, startPos);
	}

	function parseExpression(): String {
		var start = pos;
		var depth = 0;
		while (!isEof()) {
			if (peek() == "{") depth++;
			else if (peek() == "}") {
				if (depth == 1) {
					break;
				}
				depth--;
			}
			advance();
		}
		var expr = input.substring(start + 1, pos);
		consume("}");
		return StringTools.trim(expr);
	}

	function transformAttributeInterpolation(value: String): String {
		var result = "";
		var i = 0;
		var lastIdx = 0;
		while (i < value.length) {
			if (value.charAt(i) == "{") {
				if (i > lastIdx) {
					if (result != "") result += " + ";
					result += "\"" + value.substring(lastIdx, i) + "\"";
				}
				var start = i + 1;
				var depth = 1;
				i++;
				while (i < value.length && depth > 0) {
					if (value.charAt(i) == "{") depth++;
					else if (value.charAt(i) == "}") depth--;
					if (depth > 0) i++;
				}
				if (result != "") result += " + ";
				result += "Std.string(" + value.substring(start, i) + ")";
				lastIdx = i + 1;
			}
			i++;
		}
		if (lastIdx < value.length) {
			if (result != "") result += " + ";
			result += "\"" + value.substring(lastIdx) + "\"";
		}
		return result;
	}

	function parseUntilChar(c: String): String {
		var start = pos;
		while (!isEof() && peek() != c) {
			advance();
		}
		return input.substring(start, pos);
	}

	function peek(offset: Int = 0): String {
		if (pos + offset >= input.length) return "";
		return input.charAt(pos + offset);
	}

	function advance(): String {
		var c = peek();
		pos++;
		if (c == "\n") {
			line++;
			col = 1;
		} else {
			col++;
		}
		return c;
	}

	function consume(s: String) {
		for (i in 0...s.length) {
			if (peek() == s.charAt(i)) {
				advance();
			} else {
			}
		}
	}

	function skipWhitespace() {
		while (!isEof() && isWhitespace(peek())) {
			advance();
		}
	}

	function isWhitespace(c: String): Bool {
		return c == " " || c == "\t" || c == "\n" || c == "\r";
	}

	function isAlphaNumeric(c: String): Bool {
		return (c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || (c >= "0" && c <= "9") || c == "_" || c == "-";
	}

	function isEof(): Bool {
		return pos >= input.length;
	}

	function getPos(): Position {
		return {
			file: file,
			line: line,
			column: col
		};
	}
}
