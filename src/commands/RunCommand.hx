package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import project.FileEnumerator;
import util.Logger;

class RunCommand {
	/** Runs the project in debug mode for the given target. */
	public static function run(args: ParsedArgs): Void {
		var target = Args.getPositional(args, 0);

		if (target == null) {
			Logger.error("please specify a target: petal run <target>");
			Logger.info("run `petal help` to see available targets.");
			return;
		}

		if (!sys.FileSystem.exists("petal.json")) {
			Logger.warn("no petal.json found -- are you in a petal project directory?");
		}

		var files = FileEnumerator.enumerate("src");
		Logger.info('found ${files.pages.length} page(s), ${files.components.length} component(s), ${files.haxeFiles.length} haxe file(s)');

		switch (target) {
			case "web":
				runWeb(args);
			case "desktop-linux" | "desktop-windows" | "desktop-macos":
				runDesktopWebview(target, args);
			case "desktop-linux-native" | "desktop-windows-native" | "desktop-macos-native":
				runDesktopNative(target, args);
			case "android" | "ios":
				runMobileWebview(target, args);
			case "android-native" | "ios-native":
				runMobileNative(target, args);
			case _:
				Logger.error('unknown target "$target"');
				Logger.info("run `petal help` to see available targets.");
		}
	}

	static function runWeb(args: ParsedArgs): Void {
		Logger.info("starting web dev server...");
		Logger.info("(web build pipeline not yet implemented)");
	}

	static function runDesktopWebview(target: String, args: ParsedArgs): Void {
		Logger.info('starting desktop webview debug session for $target...');
		Logger.info("(desktop webview pipeline not yet implemented)");
	}

	static function runDesktopNative(target: String, args: ParsedArgs): Void {
		Logger.info('starting desktop native debug session for $target...');
		Logger.info("(desktop native pipeline not yet implemented)");
	}

	static function runMobileWebview(target: String, args: ParsedArgs): Void {
		Logger.info('starting mobile webview debug session for $target...');
		Logger.info("(mobile webview pipeline not yet implemented)");
	}

	static function runMobileNative(target: String, args: ParsedArgs): Void {
		Logger.info('starting mobile native debug session for $target...');
		Logger.info("(mobile native pipeline not yet implemented)");
	}
}
