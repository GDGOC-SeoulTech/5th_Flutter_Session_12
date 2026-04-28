import 'dart:io';
import 'dart:convert';

//전체흐름
// 서버 실행
//   → 포트 8080 열고 대기
//     → 클라이언트 접속하면 _handleClient() 호출
//       → 메시지 오면 모두에게 브로드캐스트

final Set<WebSocket> clients = {};

// 1. 서버시작 :
void main() async {
  // 0.0.0.0 = 모든 IP에서 접속 허용, 8080 = 포트 번호
  final server = await HttpServer.bind('0.0.0.0', 8080);

  print('✅ 채팅 서버 실행 중 → ws://localhost:8080');
  print('📡 이 IP 공유하세요: ${await _getLocalIp()}:8080');

  await for (HttpRequest request in server) {
    // HTTP 요청을 WebSocket으로 업그레이드
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _handleClient(socket);
    }
  }
}
// 2. 클라이언트 처리

void _handleClient(WebSocket socket) {
  // 새로 접속한 클라이언트 저장
  clients.add(socket);
  print('🟢 접속: 현재 ${clients.length}명');

  // 메세지를 받으면 -> 모든 사람에게 뿌림.

  socket.listen(
    (data) {
      print('📨 메시지 수신: $data');
      for (final client in clients) {
        if (client.readyState == WebSocket.open) {
          client.add(data);
        }
      }
    },
    onDone: () {
      // 클라이언트 연결 끊기면 목록에서 제거
      clients.remove(socket);
      print('🔴 퇴장: 현재 ${clients.length}명');
    },
    onError: (error) {
      clients.remove(socket);
    },
  );
}

// 4. 현재 기기의 로컬 IP 주소 가져오기
Future<String> _getLocalIp() async {
  final interfaces = await NetworkInterface.list();
  for (final interface in interfaces) {
    for (final addr in interface.addresses) {
      if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
        return addr.address;
      }
    }
  }
  return 'localhost';
}
