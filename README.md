# TRANSCRIPT
Esse script serve para **transformar áudio em texto automaticamente**, usando a ferramenta **Whisper** (da OpenAI).

Funciona bem para **português** e não exige configuração manual complicada.

---

## O que dá pra fazer com isso

- Converter **áudio (.mp4, .mp3, .wav, etc)** em **texto**
- Usar para:
  - aulas
  - reuniões
  - vídeos
  - áudios longos

---

## O que você precisa ter

Antes de rodar, o computador precisa ter:

- Linux
- Internet (na primeira vez)
- Esses programas serão instalados:
  ```bash
 git ffmpeg cmake build-essential
```

---

## Como usar (passo a passo)

### 1️⃣ Instalação:

```bash
git clone https://github.com/lguifcosta/trascripter.git  
cd unawin  
./install.sh  
```

---

### 2️⃣ Rodar o script com qualquer áudio

```bash
transcript audio.mp3
```

Pronto.  
Ele vai:

- baixar tudo sozinho
    
- converter o áudio
    
- gerar o texto
    

---

## Resultado

Se o áudio se chama:

```text
audio.mp3
```

O texto final será:

```text
audio.txt
```

No mesmo lugar onde você rodou o script.

---

## Modelos (opcional – pode ignorar)

Se você **não passar nada**, ele usa um modelo padrão (rápido).

Se quiser mais qualidade (mais lento):

```bash
transcript audio.mp3 ggml-large-v3.bin
```

Para iniciantes: **não precisa mexer nisso**.

---

## Idioma

O script já vem configurado para **português**.  
Não precisa fazer nada.

---

# Licença

MIT


