import 'package:flutter/material.dart';
import 'package:signalr_netcore/hub_connection.dart';
import '../../Service/ApiService.dart';
import '../../Service/SignalRService.dart';

class ChatMessage {
  final String text;
  final bool isMe;
  ChatMessage({required this.text, required this.isMe});
}

class ChatScreen extends StatefulWidget {
  final int myUserId;
  final int friendId;
  final String friendName;
  final bool isFriendOnline;

  const ChatScreen({
    super.key,
    required this.myUserId,
    required this.friendId,
    required this.friendName,
    this.isFriendOnline = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  late bool _isFriendOnline;
  String _myConnectionStatus = "Đang kết nối...";

  @override
  void initState() {
    super.initState();
    _isFriendOnline = widget.isFriendOnline;
    _ensureConnection();
    _setupSignalRListener();
    _loadChatHistory();
  }

  Future<void> _loadChatHistory() async {
    final history = await ApiService.getChatHistory(widget.myUserId, widget.friendId);
    if (mounted) {
      setState(() {
        _messages.clear();
        for (var item in history) {
          _messages.add(ChatMessage(
            text: item['content'],
            isMe: item['isMe'],
          ));
        }
      });
      _scrollToBottom();
    }
  }

  Future<void> _ensureConnection() async {
    if (SignalRService.hubConnection == null ||
        SignalRService.hubConnection!.state != HubConnectionState.Connected) {
      if(mounted) setState(() => _myConnectionStatus = "Đang kết nối lại...");
      await SignalRService.initSignalR(widget.myUserId);
    }

    if (SignalRService.hubConnection?.state == HubConnectionState.Connected) {
      if(mounted) setState(() => _myConnectionStatus = "Đã kết nối");
    } else {
      if(mounted) setState(() => _myConnectionStatus = "Mất kết nối");
    }
  }

  void _setupSignalRListener() {
    if (SignalRService.hubConnection == null) return;

    SignalRService.hubConnection?.on("ReceiveMessage", _handleNewMessage);

    SignalRService.hubConnection?.on("UserOnline", (args) {
      if (args != null && args.isNotEmpty && args[0].toString() == widget.friendId.toString()) {
        if(mounted) setState(() => _isFriendOnline = true);
      }
    });

    SignalRService.hubConnection?.on("UserOffline", (args) {
      if (args != null && args.isNotEmpty && args[0].toString() == widget.friendId.toString()) {
        if(mounted) setState(() => _isFriendOnline = false);
      }
    });

    SignalRService.hubConnection?.onclose( ({Exception? error}) {
      if (mounted) setState(() => _myConnectionStatus = "Mất kết nối server");
    });
  }

  void _handleNewMessage(List<Object?>? args) {
    if (args != null && args.length >= 2) {
      final senderId = args[0].toString();
      final message = args[1].toString();
      if (senderId == widget.friendId.toString()) {
        if(mounted) {
          setState(() {
            _messages.add(ChatMessage(text: message, isMe: false));
          });
          _scrollToBottom();
        }
      }
    }
  }

  @override
  void dispose() {
    SignalRService.hubConnection?.off("ReceiveMessage", method: _handleNewMessage);
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (SignalRService.hubConnection?.state != HubConnectionState.Connected) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Mất kết nối. Đang thử lại..."), backgroundColor: Colors.orange)
      );
      await _ensureConnection();
      if (SignalRService.hubConnection?.state != HubConnectionState.Connected) return;
    }

    setState(() {
      _messages.add(ChatMessage(text: text, isMe: true));
    });
    _controller.clear();
    _scrollToBottom();

    await SignalRService.sendMessage(widget.friendId.toString(), text);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.indigo,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.friendName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                      color: _isFriendOnline ? Colors.greenAccent : Colors.grey,
                      shape: BoxShape.circle
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                    _isFriendOnline ? "Đang hoạt động" : "Không hoạt động",
                    style: TextStyle(fontSize: 12, color: _isFriendOnline ? Colors.greenAccent : Colors.white54)
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _ensureConnection)
        ],
      ),
      // 👇 SỬA LỖI Ở ĐÂY: Thêm SafeArea để tránh bị tràn pixel phía dưới
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return Align(
                    alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: msg.isMe ? Colors.blueAccent : Colors.grey[800],
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(msg.text, style: const TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.black26,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Nhập tin nhắn...",
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.blueAccent,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}