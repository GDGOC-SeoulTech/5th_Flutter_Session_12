import 'package:flutter/material.dart';
import 'dart:io';
import 'chat_screen.dart';

void main() {
  runApp(const ChatApp());
}

// 1. 프로그램의 시작점 (랜딩페이지))
class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '스터디 채팅',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C63FF)),
        useMaterial3: true,
      ),
      home: const JoinScreen(),
    );
  }
}
//2. 닉네임 입력화면
//

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

// 상태변수들
class _JoinScreenState extends State<JoinScreen> {
  final _nicknameController = TextEditingController();
  final _ipController = TextEditingController(text: 'XXX.XXX.0.');
  bool _isConnecting = false;
  String? _error;
// 3.  connect함수

  Future<void> _connect() async {
    final nickname = _nicknameController.text.trim();
    final ip = _ipController.text.trim();

    if (nickname.isEmpty) {
      setState(() => _error = '닉네임을 입력해주세요');
      return;
    }

    setState(() {
      _isConnecting = true;
      _error = null;
    });

    try {
      // 서버에 연결 시도
      final socket = await WebSocket.connect('ws://$ip:8080');

      if (!mounted) return;

      //연결 성공 시 -> 채팅화면으로 이동
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(socket: socket, nickname: nickname),
        ),
      );
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _error = '연결 실패 — IP 주소를 확인해주세요';
      });
    }
  }
  // 4. build함수 는 UI를 그리는 담당이다.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '스터디\n채팅방',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF6C63FF),
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 40),
              // 공유한 IP 입력
              TextField(
                controller: _ipController,
                decoration: InputDecoration(
                  labelText: '서버 IP',
                  hintText: '192.168.0.X',
                  prefixIcon: const Icon(Icons.wifi),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              // 닉네임 입력
              TextField(
                controller: _nicknameController,
                decoration: InputDecoration(
                  labelText: '닉네임',
                  hintText: '이름 입력',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onSubmitted: (_) => _connect(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: const TextStyle(color: Colors.red, fontSize: 13)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isConnecting ? null : _connect,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('입장하기', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
