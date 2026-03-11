package parser;

typedef Position = {
	var file: String;
	var line: Int;
	var column: Int;
}

enum Attribute {
	Static(name: String, value: String, pos: Position);
	Dynamic(name: String, expr: String, pos: Position);
	Event(name: String, expr: String, pos: Position);
}

enum Node {
	Element(tag: String, attributes: Array<Attribute>, children: Array<Node>, pos: Position);
	Text(content: String, pos: Position);
	Interpolation(expr: String, pos: Position);
	If(condition: String, thenBranch: Array<Node>, elseBranch: Null<Array<Node>>, pos: Position);
	For(item: String, list: String, body: Array<Node>, pos: Position);
	Slot(name: Null<String>, pos: Position);
}
