# 02.4 — Contact Wall Jump + Mantling
Base: ArenaShooter(1).rar (02.3c). Aplicar na raiz do projeto. Não contém configurações do projeto nem builds.

## Testes manuais
1. No laboratório, pressione F5 e capture o mouse.
2. Pule junto a uma parede alta, solte Espaço, mantenha a tecla em direção à parede (A se ela estiver à esquerda) e pressione Espaço novamente. Deve afastar o corpo da parede, com impulso para cima. A disponibilidade de wall jump muda para USED; double jump não é consumido.
3. Em pleno ar longe de paredes, Espaço deve continuar acionando double jump. Double tap WASD permanece para dodge terrestre; não é mais o comando de wall jump.
4. Vá ao bloco sinalizado MANTLE 0.9 m. Olhe para o bloco, aproxime-se em pé, segure W e pressione Espaço. Repita no bloco de 1.3 m. Deve subir por uma trajetória suave. Pode também acionar no ar quando a borda está dentro do alcance relativo aos pés. Uma borda baixa à frente tem prioridade sobre wall jump frontal. Não deve atravessar paredes altas ou teto.
5. Segure Espaço durante o mantle: não deve iniciar bunny hop imediatamente após terminar; solte e pressione novamente. R deve cancelar o mantle e restaurar o estado.
6. Confirme crouch hold, sprint lock, jump pads verticais, aterrissagem e HUD redimensionável.

## Teste automatizado novo (não executado neste ambiente)
No terminal com o executável Godot 4 disponível: `godot --headless --path . --script res://tests/wall_mantle_regression.gd`.
O teste cobre os detectores e a trajetória de mantle; não substitui os testes manuais de entrada e câmera.
Exporte novamente para Web para testar a versão atual no navegador.
