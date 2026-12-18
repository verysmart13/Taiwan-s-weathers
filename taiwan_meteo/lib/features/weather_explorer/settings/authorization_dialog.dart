import 'package:flutter/material.dart';

import '../app/authorization_session.dart';
import '../app/weather_controller.dart';
import '../shared_widgets/theme.dart';

String authStatusLabel(AuthStatus status) => switch (status) {
  AuthStatus.unset => 'API 設定',
  AuthStatus.entered => '已輸入授權碼',
  AuthStatus.verified => '授權驗證成功',
  AuthStatus.rejected => '授權碼被拒絕',
};

String _statusDescription(AuthStatus status) => switch (status) {
  AuthStatus.unset => '目前未設定授權碼，畫面為示範資料。',
  AuthStatus.entered => '已輸入授權碼，尚未收到氣象署成功回應。',
  AuthStatus.verified => '已收到氣象署API成功回應。',
  AuthStatus.rejected => '授權碼無效或無權存取，請檢查設定。',
};

/// Opens the "API設定" dialog. The field never shows the current value.
Future<void> showAuthorizationDialog(
  BuildContext context,
  WeatherController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => AuthorizationDialog(controller: controller),
  );
}

class AuthorizationDialog extends StatefulWidget {
  const AuthorizationDialog({super.key, required this.controller});

  final WeatherController controller;

  @override
  State<AuthorizationDialog> createState() => _AuthorizationDialogState();
}

class _AuthorizationDialogState extends State<AuthorizationDialog> {
  final TextEditingController _field = TextEditingController();
  bool _obscured = true;
  String? _error;

  @override
  void dispose() {
    _field.clear();
    _field.dispose();
    super.dispose();
  }

  void _apply() {
    final result = widget.controller.applyAuthorization(_field.text);
    final message = AuthorizationSession.messageFor(result);
    if (message != null) {
      setState(() => _error = message);
      return;
    }
    Navigator.of(context).pop();
  }

  void _clear() {
    widget.controller.clearAuthorization();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final hasKey = controller.isLive;
    return AlertDialog(
      title: const Text('API設定'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '輸入氣象署開放資料平臺的會員授權碼後，App 會以官方 HTTPS API 取得目前畫面的資料。',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: Gap.m),
              Text(
                _statusDescription(controller.authStatus),
                key: const ValueKey('authorization-status'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Gap.l),
              TextField(
                key: const ValueKey('authorization-field'),
                controller: _field,
                autofocus: true,
                obscureText: _obscured,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                textCapitalization: TextCapitalization.none,
                keyboardType: TextInputType.visiblePassword,
                onSubmitted: (_) => _apply(),
                decoration: InputDecoration(
                  labelText: 'Authorization',
                  hintText: '輸入你的會員授權碼',
                  helperText: hasKey ? '已設定；留白可保留現有授權碼' : null,
                  helperMaxLines: 2,
                  errorText: _error,
                  errorMaxLines: 3,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Gap.s),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('authorization-visibility'),
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  label: Text(_obscured ? '顯示' : '隱藏'),
                ),
              ),
              const SizedBox(height: Gap.s),
              Text(
                '授權碼只保存在這次執行的記憶體中，不會寫入裝置；關閉或重新啟動 App 後需重新輸入。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (hasKey)
          TextButton(
            key: const ValueKey('authorization-clear'),
            onPressed: _clear,
            child: const Text('清除授權碼'),
          ),
        TextButton(
          key: const ValueKey('authorization-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('authorization-apply'),
          onPressed: _apply,
          child: const Text('套用授權碼'),
        ),
      ],
    );
  }
}
