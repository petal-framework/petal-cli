package util;

#if sys
import sys.net.Host;
import sys.net.Socket;
#end

/**
  A very simple HTTP server for serving static files during development.
**/
class HttpServer {
	var port: Int;
	var root: String;

	/**
	  Creates a new HTTP server instance.

	  @param root The directory to serve files from.
	  @param port The port to listen on.
	**/
	public function new(root: String, port: Int = 3000) {
		this.root = root;
		this.port = port;
	}

	/**
	  Starts the HTTP server on the configured port.
	**/
	public function start() {
		var socket = new Socket();
		socket.bind(new Host("localhost"), port);
		socket.listen(10);
		
		Logger.info('Dev server started at http://localhost:$port');

		while (true) {
			var client = socket.accept();
			handleRequest(client);
		}
	}

	function handleRequest(client: Socket) {
		try {
			var line = "";
			try {
				line = client.input.readLine();
			} catch (e: Dynamic) {
				client.close();
				return;
			}
			
			var parts = line.split(" ");
			if (parts.length < 2) {
				client.close();
				return;
			}

			var path = parts[1];
			var filePath = root + path;
			
			if (path == "/" || !sys.FileSystem.exists(filePath) || sys.FileSystem.isDirectory(filePath)) {
				filePath = root + "/index.html";
			}
			
			if (sys.FileSystem.exists(filePath)) {
				var content = sys.io.File.getBytes(filePath);
				var ext = haxe.io.Path.extension(filePath);
				var contentType = switch (ext) {
					case "html": "text/html";
					case "js": "application/javascript";
					case "css": "text/css";
					case _: "application/octet-stream";
				};

				try {
					client.write("HTTP/1.1 200 OK\r\n");
					client.write('Content-Type: $contentType\r\n');
					client.write('Content-Length: ${content.length}\r\n');
					client.write("Connection: close\r\n\r\n");
					client.output.write(content);
					client.output.flush();
				} catch (e: Dynamic) {}
			} else {
				try {
					client.write("HTTP/1.1 404 Not Found\r\n\r\n");
				} catch (e: Dynamic) {}
			}
			client.close();
		} catch (e: Dynamic) {
			try { client.close(); } catch (c: Dynamic) {}
		}
	}
}
