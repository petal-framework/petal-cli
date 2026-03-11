package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import project.FileEnumerator;
import parser.PetalParser;
import codegen.Codegen;
import util.Logger;
import util.ToolManager;

/**
  Handler for the `petal build` command.
**/
class BuildCommand {
	/**
	  Builds the project for the given target, optionally in release mode.

	  @param args The parsed command line arguments.
	**/
	public static function run(args: ParsedArgs): Void {
		var target = Args.getPositional(args, 0);

		if (target == null) {
			Logger.error("please specify a target: petal build <target>");
			Logger.info("run `petal help` to see available targets.");
			return;
		}

		if (!sys.FileSystem.exists("petal.json")) {
			Logger.warn("no petal.json found -- are you in a petal project directory?");
		}

		var isRelease = Args.hasFlag(args, "release");
		var mode = isRelease ? "release" : "debug";

		Logger.info('building $target ($mode)...');

		var files = FileEnumerator.enumerate("src");
		Logger.info('found ${files.pages.length} page(s), ${files.components.length} component(s), ${files.haxeFiles.length} haxe file(s)');

		if (!sys.FileSystem.exists(".petal/generated")) {
			sys.FileSystem.createDirectory(".petal/generated");
		}

		var allStyles = new StringBuf();

		for (page in files.pages) {
			var content = sys.io.File.getContent(page.path);
			var parsed = PetalParser.parse(content, page.path);
			
			if (parsed.style != null) {
				allStyles.add(scopeCss(parsed.style, page.name));
				allStyles.add("\n");
			}

			var className = page.name;
			var gen = new Codegen(parsed, className);
			var hxCode = gen.generate();
			
			sys.io.File.saveContent('.petal/generated/$className.hx', hxCode);
		}

		for (comp in files.components) {
			var content = sys.io.File.getContent(comp.path);
			var parsed = PetalParser.parse(content, comp.path);
			
			if (parsed.style != null) {
				allStyles.add(scopeCss(parsed.style, comp.name));
				allStyles.add("\n");
			}

			var className = comp.name;
			var gen = new Codegen(parsed, className);
			var hxCode = gen.generate();
			
			sys.io.File.saveContent('.petal/generated/$className.hx', hxCode);
		}

		var mainContent = "import petal.Router;\n";
		mainContent += "class Main {\n";
		mainContent += "    static function main() {\n";
		mainContent += "        #if js\n";
		mainContent += "        var routes = new Map<String, Void -> petal.Component>();\n";
		for (page in files.pages) {
			mainContent += '        routes.set("${page.route}", () -> new ${page.name}());\n';
		}
		mainContent += "        var container = js.Browser.document.getElementById('app');\n";
		mainContent += "        var router = new Router(routes, container);\n";
		mainContent += "        router.start();\n";
		mainContent += "        #end\n";
		mainContent += "    }\n";
		mainContent += "}\n";
		sys.io.File.saveContent(".petal/generated/Main.hx", mainContent);

		var hxml = "-cp .petal/generated\n";
		hxml += "-cp src\n";
		hxml += "-cp " + ToolManager.getRuntimePath() + "\n";
		hxml += "-main Main\n";
		
		if (isRelease) {
			hxml += "-dce full\n";
			hxml += "-D analyzer-optimize\n";
		} else {
			hxml += "-debug\n";
		}

		if (target == "web") {
			if (!sys.FileSystem.exists("dist")) sys.FileSystem.createDirectory("dist");
			hxml += "-js dist/app.js\n";
			
			var css = allStyles.toString();
			if (isRelease) css = minifyCss(css);
			sys.io.File.saveContent("dist/app.css", css);

			var html = "<!DOCTYPE html>\n<html>\n<head>\n";
			html += "    <meta charset=\"UTF-8\">\n";
			html += "    <title>Petal App</title>\n";
			html += "    <link rel=\"stylesheet\" href=\"app.css\">\n";
			html += "</head>\n";
			html += "<body><div id=\"app\"></div><script src=\"app.js\"></script></body>\n</html>";
			sys.io.File.saveContent("dist/index.html", html);
		}

		sys.io.File.saveContent(".petal/build.hxml", hxml);

		Logger.info("compiling with haxe...");
		
		var haxeArgs = [".petal/build.hxml"];
		try {
			var socket = new sys.net.Socket();
			socket.connect(new sys.net.Host("localhost"), 6000);
			socket.close();
			haxeArgs.unshift("--connect");
			haxeArgs.insert(1, "6000");
		} catch (e: Dynamic) {}

		var process = new sys.io.Process("haxe", haxeArgs);
		var stderr = process.stderr.readAll().toString();
		var exitCode = process.exitCode();

		if (exitCode != 0) {
			Logger.error("haxe compilation failed:");
			Sys.stderr().writeString(stderr);
		} else {
			if (isRelease && target == "web") {
				minifyProductionFiles();
			}
			Logger.info("build successful!");
		}
	}

	static function scopeCss(css: String, scopeId: String): String {
		var r = ~/^([^@{};]+)\s*\{/gm;
		var result = css;
		var offset = 0;
		while (r.matchSub(result, offset)) {
			var p = r.matchedPos();
			var selectors = r.matched(1);
			var parts = selectors.split(",");
			var scopedSelectors = [];
			for (s in parts) {
				var trimmed = StringTools.trim(s);
				if (trimmed != "") scopedSelectors.push('$trimmed[data-p="$scopeId"]');
			}
			var newSelectors = scopedSelectors.join(", ");
			var replacement = newSelectors + " {";
			result = result.substring(0, p.pos) + replacement + result.substring(p.pos + r.matched(0).length);
			offset = p.pos + replacement.length;
		}
		return result;
	}

	static function minifyCss(css: String): String {
		var r = ~/\/\*[\s\S]*?\*\//g;
		var result = r.replace(css, "");
		result = ~/[ \t\r\n]+/g.replace(result, " ");
		result = ~/ ?([\{\}\:\;\,]) ?/g.replace(result, "$1");
		return StringTools.trim(result);
	}

	static function minifyProductionFiles() {
		try {
			var esbuild = ToolManager.getToolPath("esbuild", "0.27.3");
			
			Logger.info("minifying with esbuild...");
			
			Sys.command(esbuild, ["dist/app.js", "--minify", "--outfile=dist/app.js", "--allow-overwrite"]);
			Sys.command(esbuild, ["dist/app.css", "--minify", "--outfile=dist/app.css", "--allow-overwrite"]);
		} catch (e: Dynamic) {
			Logger.warn('Failed to minify with esbuild: $e');
		}
	}
}
