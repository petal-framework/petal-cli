package cli;

class Prompt {
	/** Asks for a text value with an optional default shown in the prompt. */
	public static function ask(question: String, ?defaultVal: String): String {
		if (defaultVal != null) {
			Sys.print('$question ($defaultVal): ');
		} else {
			Sys.print('$question: ');
		}
		var input = StringTools.trim(Sys.stdin().readLine());
		if (input == "" && defaultVal != null)
			return defaultVal;
		return input;
	}

	/** Asks the user to pick one option from a list. */
	public static function pick(question: String, options: Array<String>, defaultIdx: Int = 0): String {
		Sys.println(question);
		for (i in 0...options.length) {
			var marker = (i == defaultIdx) ? ">" : " ";
			Sys.println('  $marker ${i + 1}. ${options[i]}');
		}
		Sys.print('choose (1-${options.length}, default ${defaultIdx + 1}): ');
		var input = StringTools.trim(Sys.stdin().readLine());
		if (input == "")
			return options[defaultIdx];
		var idx = Std.parseInt(input);
		if (idx == null || idx < 1 || idx > options.length) {
			Sys.println("invalid choice, using default.");
			return options[defaultIdx];
		}
		return options[idx - 1];
	}

	/** Asks for a yes/no confirmation. */
	public static function confirm(question: String, defaultYes: Bool = true): Bool {
		var hint = defaultYes ? "Y/n" : "y/N";
		Sys.print('$question ($hint): ');
		var input = StringTools.trim(Sys.stdin().readLine()).toLowerCase();
		if (input == "")
			return defaultYes;
		return input == "y" || input == "yes";
	}
}
