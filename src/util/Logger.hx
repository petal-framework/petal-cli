package util;

class Logger {
	static final RESET = "\x1b[0m";
	static final RED = "\x1b[31m";
	static final GREEN = "\x1b[32m";
	static final YELLOW = "\x1b[33m";
	static final CYAN = "\x1b[36m";
	static final BOLD = "\x1b[1m";
	static final DIM = "\x1b[2m";

	/** Prints an info message to stdout. */
	public static function info(msg: String): Void {
		Sys.println('${CYAN}info${RESET}  $msg');
	}

	/** Prints a success message to stdout. */
	public static function success(msg: String): Void {
		Sys.println('${GREEN}ok${RESET}    $msg');
	}

	/** Prints a warning message to stdout. */
	public static function warn(msg: String): Void {
		Sys.println('${YELLOW}warn${RESET}  $msg');
	}

	/** Prints an error message to stderr. */
	public static function error(msg: String): Void {
		Sys.stderr().writeString('${RED}error${RESET} $msg\n');
	}

	/** Prints an error message to stderr and exits with code 1. */
	public static function fatal(msg: String): Void {
		Sys.stderr().writeString('${RED}error${RESET} $msg\n');
		Sys.exit(1);
	}

	/** Prints the full CLI help text. */
	public static function printHelp(): Void {
		Sys.println('');
		Sys.println('${BOLD}petal${RESET} ${DIM}-- the petal framework cli${RESET}');
		Sys.println('');
		Sys.println('${BOLD}usage:${RESET} petal <command> [options]');
		Sys.println('');
		Sys.println('${BOLD}commands:${RESET}');
		Sys.println('  new [name]              create a new petal project');
		Sys.println('  run <target>            run in debug mode with hot reload');
		Sys.println('  build <target>          build for a target platform');
		Sys.println('  add <package>           add a package to the project');
		Sys.println('  update [package]        update one or all packages');
		Sys.println('  lint                    lint the project source');
		Sys.println('  lsp                     start the language server');
		Sys.println('  help                    show this message');
		Sys.println('');
		Sys.println('${BOLD}targets:${RESET}');
		Sys.println('  web                     html + css + js bundle');
		Sys.println('  desktop-linux           linux (webview)');
		Sys.println('  desktop-linux-native    linux (skia renderer)');
		Sys.println('  desktop-windows         windows (webview)');
		Sys.println('  desktop-windows-native  windows (skia renderer)');
		Sys.println('  desktop-macos           macos (webview)');
		Sys.println('  desktop-macos-native    macos (skia renderer)');
		Sys.println('  android                 android (webview)');
		Sys.println('  android-native          android (skia renderer)');
		Sys.println('  ios                     ios (webview)');
		Sys.println('  ios-native              ios (skia renderer)');
		Sys.println('');
		Sys.println('${BOLD}flags:${RESET}');
		Sys.println('  --release               build in release mode (build only)');
		Sys.println('  --template=<url>        git repo to use as template (new only)');
		Sys.println('');
	}
}
