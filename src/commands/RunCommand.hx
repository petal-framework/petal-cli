package commands;

import cli.Args;
import cli.Args.ParsedArgs;
import project.FileEnumerator;
import util.Logger;
import util.HttpServer;

/**
  Handler for the `petal run` command.
**/
class RunCommand {
	/**
	  Runs the project in debug mode for the given target, with watch support.

	  @param args The parsed command line arguments.
	**/
	public static function run(args: ParsedArgs): Void {
		var target = Args.getPositional(args, 0);

		if (target == null) {
			Logger.error("please specify a target: petal run <target>");
			return;
		}

		switch (target) {
			case "web":
				runWeb(args);
			case _:
				Logger.error('Target "$target" not yet supported for run command.');
		}
	}

	static function runWeb(args: ParsedArgs) {
		Logger.info("starting web dev server...");

		BuildCommand.run(args);

		Logger.info("starting haxe compilation server...");
		var haxeServer = new sys.io.Process("haxe", ["--wait", "6000"]);
		
		haxe.MainLoop.addThread(() -> {
			watchFiles(args);
		});

		var server = new HttpServer("dist", 3000);
		server.start();
	}

	static function watchFiles(args: ParsedArgs) {
		var lastModified = new Map<String, Float>();
		var initialRun = true;
		
		while (true) {
			var files = FileEnumerator.enumerate("src");
			var currentFiles = files.pages.concat(files.components);
			var changed = false;

			for (file in currentFiles) {
				var stat = sys.FileSystem.stat(file.path);
				var mtime = stat.mtime.getTime();
				
				if (lastModified.exists(file.path)) {
					if (mtime > lastModified.get(file.path)) {
						Logger.info('file changed: ${file.path}');
						changed = true;
					}
				} else {
					if (!initialRun) {
						Logger.info('new file: ${file.path}');
						changed = true;
					}
				}
				lastModified.set(file.path, mtime);
			}

			var trackedPaths = [for (k in lastModified.keys()) k];
			for (path in trackedPaths) {
				var stillExists = false;
				for (f in currentFiles) {
					if (f.path == path) {
						stillExists = true;
						break;
					}
				}
				if (!stillExists) {
					Logger.info('file deleted: $path');
					lastModified.remove(path);
					changed = true;
				}
			}

			if (changed) {
				BuildCommand.run(args);
			}

			initialRun = false;
			Sys.sleep(0.5);
		}
	}
}
