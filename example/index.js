import { registerRootComponent } from 'expo';
import React, { useEffect, useState } from 'react';
import { ScrollView, Text, View } from 'react-native';
import { Kiwi } from 'kiwi-nlp-expo';

const input = '😀 밥을 먹었다. 날씨가 추워요.';

function App() {
  const [result, setResult] = useState('Loading Kiwi…');

  useEffect(() => {
    const kiwi = new Kiwi({ modelType: 'cong' });
    kiwi.tokenize(input).then(
      tokens => {
        console.info('KIWI_EXPO_SMOKE', JSON.stringify(tokens));
        setResult(tokens.map(t => [t.form, t.tag, t.lemma, `[${t.start}, ${t.end})`].join('  ')).join('\n'));
      },
      error => {
        console.error('KIWI_EXPO_SMOKE', error);
        setResult(String(error));
      },
    );
  }, []);

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={{ padding: 24 }}>
      <View style={{ gap: 16 }}>
        <Text style={{ fontSize: 24 }}>{input}</Text>
        <Text>Kiwi {Kiwi.engineVersion} · Recommended ConG {Kiwi.recommendedModel.version}</Text>
        <Text style={{ fontSize: 17 }}>{result}</Text>
      </View>
    </ScrollView>
  );
}

registerRootComponent(App);
