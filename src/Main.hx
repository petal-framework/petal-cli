import cli.Args;
import commands.AddCommand;
import commands.BuildCommand;
import commands.LintCommand;
import commands.NewCommand;
import commands.RunCommand;
import util.Logger;

class Main {
	static function main() {
		var args = Args.parse(Sys.args());
		switch (args.command) {
			case "new":
				NewCommand.run(args);
			case "run":
				RunCommand.run(args);
			case "build":
				BuildCommand.run(args);
			case "lint":
				LintCommand.run(args);
			case "lsp":
				LintCommand.runLsp(args);
			case "add":
				AddCommand.run(args);
			case "update":
				AddCommand.update(args);
			case "help" | "":
				Logger.printHelp();
			case cmd:
				Logger.warn('unknown command: $cmd');
				Logger.printHelp();
		}
	}
}
