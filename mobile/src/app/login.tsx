import { router } from 'expo-router';
import { useState } from 'react';
import { KeyboardAvoidingView, Platform, Pressable, StyleSheet, Text, TextInput } from 'react-native';

import { useAuth } from '../auth/AuthContext';
import { Button } from '../components/Button';
import { ErrorBanner } from '../components/ErrorBanner';
import { colors, radius, spacing } from '../components/theme';
import { currentLanguage, t } from '../i18n';

export default function LoginScreen() {
  const { login, signup } = useAuth();
  const [mode, setMode] = useState<'login' | 'signup'>('login');
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState(__DEV__ ? 'demo@roadlink.dev' : '');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<unknown>(null);
  const [loading, setLoading] = useState(false);

  const submit = async () => {
    setLoading(true);
    setError(null);
    try {
      if (mode === 'login') await login(email.trim(), password);
      else await signup({ email: email.trim(), password, full_name: fullName.trim(), locale: currentLanguage() });
      router.back();
    } catch (e) {
      setError(e);
    } finally {
      setLoading(false);
    }
  };

  return (
    <KeyboardAvoidingView style={styles.container} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      {mode === 'signup' ? (
        <TextInput style={styles.input} placeholder={t('auth.fullName')} value={fullName} onChangeText={setFullName} />
      ) : null}
      <TextInput
        style={styles.input}
        placeholder={t('auth.email')}
        autoCapitalize="none"
        keyboardType="email-address"
        value={email}
        onChangeText={setEmail}
      />
      <TextInput style={styles.input} placeholder={t('auth.password')} secureTextEntry value={password} onChangeText={setPassword} />
      {error ? <ErrorBanner error={error} /> : null}
      <Button title={mode === 'login' ? t('auth.login') : t('auth.signup')} onPress={submit} loading={loading} />
      <Pressable onPress={() => setMode(mode === 'login' ? 'signup' : 'login')}>
        <Text style={styles.switch}>{mode === 'login' ? t('auth.switchToSignup') : t('auth.switchToLogin')}</Text>
      </Pressable>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, padding: spacing.xl, gap: spacing.md },
  input: { backgroundColor: colors.surface, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, padding: spacing.md, fontSize: 16 },
  switch: { color: colors.primary, textAlign: 'center', marginTop: spacing.md },
});
