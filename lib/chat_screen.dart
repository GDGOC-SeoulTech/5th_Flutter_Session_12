import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:async';

// 1. 메시지 하나를 담는 데이터 모델( json -> 객체로 )
class Message {
  final String nickname;
  final String text;
  final bool isMe; // 내가 보낸 메시지인지 : 말풍선 방향 결정
  final DateTime time;

  Message({
    required this.nickname,
    required this.text,
    required this.isMe,
    required this.time,
  });
}

class ChatScreen extends StatefulWidget {
  final WebSocket socket; // main.dart에서 연결한 소켓
  final String nickname; // 입력한 닉네임

  const ChatScreen({super.key, required this.socket, required this.nickname});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

// 2. 상태변수

class _ChatScreenState extends State<ChatScreen> {
  final List<Message> _messages = [];

  final _controller = TextEditingController();

  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
  }

  // 3. 자동 스크롤

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // 4. 메시지 전송

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // JSON으로 묶어서 전송
    widget.socket.add(jsonEncode({
      'nickname': widget.nickname,
      'text': text,
    }));

    _controller.clear();
  }

  // 5. dispose — 위젯이 화면에서 완전히 사라질 때 딱 한 번 실행

  @override
  void dispose() {
    widget.socket.close(); // WebSocket 연결 종료
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        title: const Text(
          '스터디 채팅방',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                widget.nickname,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            // 6. StreamBuilder
            child: StreamBuilder<dynamic>(
              stream: widget.socket,
              builder: (context, snapshot) {
                // <서버 연결이 끊겼을 때>
                if (snapshot.connectionState == ConnectionState.done) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('서버 연결이 끊어졌어요')),
                    );
                  });
                }

                // 에러가 발생했을 때 에러 화면 표시
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      '연결 오류가 발생했어요',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                // 7. 새 데이터처리

                if (snapshot.hasData) {
                  final json = jsonDecode(snapshot.data);

                  final message = Message(
                    nickname: json['nickname'],
                    text: json['text'],
                    isMe: json['nickname'] == widget.nickname,
                    time: DateTime.now(),
                  );

                  // 중복 방지: 같은 메시지가 두 번 추가되지 않도록 체크
                  if (_messages.isEmpty ||
                      _messages.last.text != message.text ||
                      _messages.last.nickname != message.nickname) {
                    _messages.add(message);
                    _scrollToBottom(); // 새 메시지 추가 후 맨 아래로 스크롤
                  }
                }

                // 메시지가 하나도 없을 때 안내 문구 표시
                if (_messages.isEmpty) {
                  return const Center(
                    child: Text(
                      '아직 메시지가 없어요\n첫 메시지를 보내보세요! 👋',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                // 8. 메시지 목록을 스크롤 가능한 리스트로 렌더링

                return ListView.builder(
                  controller: _scrollController, // 자동 스크롤 연결
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) => _MessageBubble(message: _messages[i]),
                );
              },
            ),
          ),

          // 메시지 입력창 + 전송 버튼
          _InputBar(controller: _controller, onSend: _sendMessage),
        ],
      ),
    );
  }
}

// 9 말풍선 위젯
class _MessageBubble extends StatelessWidget {
  final Message message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        // 내 메시지 → 오른쪽 / 상대 메시지 → 왼쪽 정렬
        mainAxisAlignment:
            message.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!message.isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF6C63FF).withOpacity(0.15),
              child: Text(
                message.nickname[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6C63FF),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: message.isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                // 상대방 메시지일 때만 닉네임 표시
                if (!message.isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(
                      message.nickname,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),

                // 말풍선 본체
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    // 내 메시지 → 보라색 / 상대 메시지 → 흰색
                    color:
                        message.isMe ? const Color(0xFF6C63FF) : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      // 보내는 방향 쪽 아래 모서리만 뾰족하게
                      // 내 메시지  → 오른쪽 아래 뾰족 (bottomRight = 4)
                      // 상대 메시지 → 왼쪽 아래 뾰족 (bottomLeft = 4)
                      bottomLeft: Radius.circular(message.isMe ? 16 : 4),
                      bottomRight: Radius.circular(message.isMe ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      // 내 메시지 → 흰색 텍스트 / 상대 메시지 → 검정 텍스트
                      color: message.isMe ? Colors.white : Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 10 메시지 입력창 + 전송 버튼
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend; // 전송 버튼 눌렸을 때 실행할 함수

  const _InputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        // 키보드가 올라오면 입력창도 같이 올라오도록
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          // 텍스트 입력창
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: '메시지 입력...',
                hintStyle: const TextStyle(color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF8F7FF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => onSend(), // 키보드 엔터 → 전송
              textInputAction: TextInputAction.send, // 키보드 버튼을 전송으로 표시
            ),
          ),
          const SizedBox(width: 8),

          // 전송 버튼
          GestureDetector(
            onTap: onSend,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFF6C63FF),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
