package project;

typedef ParsedPetal = {
	var script: Null<String>;
	var style: Null<String>;
	var template: String;
}

class PetalParser {
	/** Parses a .petal file at the given path into its script, style, and template sections. */
	public static function parseFile(path: String): ParsedPetal {
		return parse(sys.io.File.getContent(path));
	}

	/** Parses raw .petal file content into its script, style, and template sections. */
	public static function parse(content: String): ParsedPetal {
		var script = extractBlock(content, "script");
		var style = extractBlock(content, "style");
		var template = StringTools.trim(stripBlocks(content, ["script", "style"]));

		return {
			script: script,
			style: style,
			template: template
		};
	}

	/** Extracts the inner content of the first matching tag, handling attributes on the open tag. */
	static function extractBlock(content: String, tag: String): Null<String> {
		var openStart = findOpenTag(content, tag);
		if (openStart == -1)
			return null;

		var openEnd = content.indexOf(">", openStart);
		if (openEnd == -1)
			return null;

		var contentStart = openEnd + 1;
		var closeTag = '</$tag>';
		var closeStart = content.toLowerCase().indexOf(closeTag, contentStart);
		if (closeStart == -1)
			return null;

		return StringTools.trim(content.substring(contentStart, closeStart));
	}

	/** Returns the content with all occurrences of the given tags and their inner content removed. */
	static function stripBlocks(content: String, tags: Array<String>): String {
		var result = content;
		for (tag in tags) {
			result = stripBlock(result, tag);
		}
		return result;
	}

	/** Removes the first occurrence of a tag block from the content string. */
	static function stripBlock(content: String, tag: String): String {
		var openStart = findOpenTag(content, tag);
		if (openStart == -1)
			return content;

		var closeTag = '</$tag>';
		var closeStart = content.toLowerCase().indexOf(closeTag, openStart);
		if (closeStart == -1)
			return content;

		var before = content.substring(0, openStart);
		var after = content.substring(closeStart + closeTag.length);
		return before + after;
	}

	/** Finds the start index of an opening tag, allowing for attributes after the tag name. */
	static function findOpenTag(content: String, tag: String): Int {
		var lower = content.toLowerCase();
		var search = '<$tag';
		var i = 0;

		while (i < lower.length) {
			var idx = lower.indexOf(search, i);
			if (idx == -1)
				return -1;

			var nextChar = lower.charAt(idx + search.length);
			if (nextChar == ">" || nextChar == " " || nextChar == "\t" || nextChar == "\n" || nextChar == "\r") {
				return idx;
			}

			i = idx + 1;
		}

		return -1;
	}
}
