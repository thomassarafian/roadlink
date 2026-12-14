import { router } from 'expo-router';
import { StyleSheet, Text, View } from 'react-native';

import { useAuth } from '../../auth/AuthContext';
import { Button } from '../../components/Button';
import { colors, spacing } from '../../components/theme';
import { t } from '../../i18n';

export default function AccountScreen() {
  const { user, logout } = useAuth();

  return (
    <View style={styles.container}>
      {user ? (
        <>
          <Text style={styles.name}>{user.full_name}</Text>
          <Text style={styles.email}>{user.email}</Text>
          <Button title={t('auth.logout')} variant="secondary" onPress={logout} />
        </>
      ) : (
        <Button title={t('auth.login')} onPress={() => router.push('/login')} />
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, padding: spacing.xl, gap: spacing.md },
  name: { fontSize: 22, fontWeight: '700', color: colors.text },
  email: { color: colors.muted, marginBottom: spacing.lg },
});
