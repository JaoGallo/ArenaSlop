02.3b — Hold Crouch / Sprint Interlock
Requer patch 02.3; compativel com 02.3a (Windowed).
Feche o jogo, faca backup de entities/player/player_controller.gd e extraia na raiz do projeto.

C: mantenha pressionado para agachar, solte para levantar. C prevalece sobre corrida padrao.
CapsLock alterna o Run Lock; Shift inverte temporariamente o modo.
Uma transicao explicita de andar para correr cancela o crouch, mesmo mantendo C.
Para agachar novamente, solte C e pressione de novo.
Espaco continua cancelando crouch no chao. Tetos baixos bloqueiam a extensao da capsula.
Sway, duracoes de transicao, velocidades, wall dodge e resolucao preservados.

Testes manuais pendentes:
- Run Lock ON: segure C correndo, depois solte. Deve abaixar e levantar suavemente.
- Run Lock OFF: segure C, pressione Shift; deve levantar e correr. Segurar C nao deve reativar crouch. Solte e pressione C para agachar novamente.
- Run Lock ON: segure Shift (andar), segure C, solte Shift (correr); deve levantar.
- Sob teto baixo, tente correr: nao deve atravessar o teto. Ao sair, deve completar a transicao.
- Teste ESC, R, salto e navegador. Sem teste de execucao Godot neste ambiente.
