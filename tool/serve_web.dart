import 'dart:io';

const _mimeTypes = <String, String>{
  '.bin': 'application/octet-stream',
  '.css': 'text/css; charset=utf-8',
  '.frag': 'text/plain; charset=utf-8',
  '.html': 'text/html; charset=utf-8',
  '.ico': 'image/x-icon',
  '.jpeg': 'image/jpeg',
  '.jpg': 'image/jpeg',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.map': 'application/json; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.otf': 'font/otf',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.symbols': 'text/plain; charset=utf-8',
  '.ttf': 'font/ttf',
  '.wasm': 'application/wasm',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

Future<void> main() async {
  final root = Directory('build/web').absolute;
  if (!root.existsSync()) {
    stderr.writeln('Build the web app first: fvm flutter build web');
    exitCode = 1;
    return;
  }

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout
    ..writeln('Serving ${root.path}')
    ..writeln('  http://localhost:$port');
  for (final interface in await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  )) {
    for (final address in interface.addresses) {
      stdout.writeln('  http://${address.address}:$port');
    }
  }
  stdout.writeln(
    'Use the LAN address on the iPhone. HTTPS is required there for the '
    'microphone and PWA features.',
  );

  await for (final request in server) {
    await _handle(request, root);
  }
}

Future<void> _handle(HttpRequest request, Directory root) async {
  final response = request.response;
  if (request.method != 'GET' && request.method != 'HEAD') {
    response.statusCode = HttpStatus.methodNotAllowed;
    await response.close();
    return;
  }

  final relative = request.uri.path == '/' ? 'index.html' : request.uri.path.substring(1);
  if (relative.split(RegExp(r'[/\\]')).contains('..')) {
    response.statusCode = HttpStatus.forbidden;
    await response.close();
    return;
  }

  final candidate = File(
    '${root.path}${Platform.pathSeparator}'
    '${relative.replaceAll('/', Platform.pathSeparator)}',
  );

  final file = await _resolve(candidate, root);
  if (file == null) {
    response.statusCode = HttpStatus.notFound;
    response.headers.contentType = ContentType.html;
    response.write('Not found');
    await response.close();
    return;
  }

  final bytes = await file.readAsBytes();
  response.headers.contentType = ContentType.parse(
    _mimeTypes[file.path.substring(file.path.lastIndexOf('.'))] ?? 'application/octet-stream',
  );
  response.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
  response.headers.contentLength = bytes.length;
  if (request.method == 'GET') {
    response.add(bytes);
  }
  await response.close();
}

Future<File?> _resolve(File candidate, Directory root) async {
  final normalized = candidate.absolute.path;
  final rootPath = root.path;
  final insideRoot = normalized == rootPath || normalized.startsWith('$rootPath${Platform.pathSeparator}');
  if (!insideRoot) {
    return null;
  }

  if (candidate.existsSync()) {
    return candidate;
  }

  final hasExtension = candidate.path.split(Platform.pathSeparator).last.contains('.');
  if (!hasExtension) {
    final index = File('${root.path}${Platform.pathSeparator}index.html');
    if (index.existsSync()) {
      return index;
    }
  }
  return null;
}
