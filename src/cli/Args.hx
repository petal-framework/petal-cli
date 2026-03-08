package cli;

typedef ParsedArgs = {
	var command: String;
	var positional: Array<String>;
	var flags: Map<String, String>;
	var boolFlags: Array<String>;
}

class Args {
	/** Parses raw sys args into a structured command line representation. */
	public static function parse(raw: Array<String>): ParsedArgs {
		var result: ParsedArgs = {
			command: "",
			positional: [],
			flags: new Map(),
			boolFlags: []
		};

		var commandSet = false;

		for (arg in raw) {
			if (StringTools.startsWith(arg, "--")) {
				var eqIdx = arg.indexOf("=");
				if (eqIdx != -1) {
					var key = arg.substr(2, eqIdx - 2);
					var val = arg.substr(eqIdx + 1);
					result.flags.set(key, val);
				} else {
					result.boolFlags.push(arg.substr(2));
				}
			} else if (!commandSet) {
				result.command = arg;
				commandSet = true;
			} else {
				result.positional.push(arg);
			}
		}

		return result;
	}

	/** Returns the value of a named flag, or a default if it isn't present. */
	public static function getFlag(args: ParsedArgs, name: String, ?defaultVal: String): Null<String> {
		if (args.flags.exists(name))
			return args.flags.get(name);
		return defaultVal;
	}

	/** Returns true if a boolean flag is present. */
	public static function hasFlag(args: ParsedArgs, name: String): Bool {
		return args.boolFlags.indexOf(name) != -1;
	}

	/** Returns a positional argument by index, or null if it isn't present. */
	public static function getPositional(args: ParsedArgs, index: Int): Null<String> {
		if (index < args.positional.length)
			return args.positional[index];
		return null;
	}
}
