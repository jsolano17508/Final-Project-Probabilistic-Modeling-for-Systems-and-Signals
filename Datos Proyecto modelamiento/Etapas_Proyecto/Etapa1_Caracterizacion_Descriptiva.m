%% ========================================================================
%  ETAPA 1: CARACTERIZACIÓN DESCRIPTIVA Y GRUPOS POBLACIONALES
%  Lee la tabla depurada generada por 'Script_Maestro_Corregimiento.m'
%  ========================================================================
clear; clc; close all;

%% 0. Carga de la base limpia desde la misma carpeta del script
carpetaScript = fileparts(mfilename('fullpath'));
archivoLimpio = fullfile(carpetaScript, 'Inventario_Arbolado_Cartagena_Limpio.csv');

opts = detectImportOptions(archivoLimpio);
opts.VariableNamingRule = 'preserve';
T_limpia = readtable(archivoLimpio, opts);

% Convertir columnas categóricas clave para agrupación
colsCat = {'Biotipo', 'Nombre científico', 'Familia', 'Nombre común', ...
           'Operador', 'categoria'};
for i = 1:numel(colsCat)
    T_limpia.(colsCat{i}) = categorical(string(T_limpia.(colsCat{i})));
end

h = T_limpia.('Altura total (en metros)');
N = numel(h);

%% 1. TABLAS DE FRECUENCIAS POR INTERVALOS DE ALTURA (Ec. 3)
% I1 = (0, 4), I2 = [4, 8), I3 = [8, 12), I4 = [12, 40]
idxI1 = (h > 0)  & (h < 4);
idxI2 = (h >= 4) & (h < 8);
idxI3 = (h >= 8) & (h < 12);
idxI4 = (h >= 12) & (h <= 40);

f_abs = [sum(idxI1); sum(idxI2); sum(idxI3); sum(idxI4)];
F_abs = cumsum(f_abs);
f_rel = (f_abs / N) * 100;
F_rel = cumsum(f_rel);

Clases = ["I1 = (0, 4) m - Arbustos o jóvenes"; ...
          "I2 = [4, 8) m - Medianos"; ...
          "I3 = [8, 12) m - Altos"; ...
          "I4 = [12, 40] m - Muy altos"];

TablaFrecuencias = table(Clases, f_abs, F_abs, round(f_rel, 2), round(F_rel, 2), ...
    'VariableNames', {'Clase_Estructural', 'Freq_Absoluta', 'Freq_Acumulada', ...
                      'Freq_Relativa_Pct', 'Freq_Rel_Acum_Pct'});

fprintf('=== 1. TABLA DE FRECUENCIAS POR INTERVALOS DE ALTURA ===\n');
disp(TablaFrecuencias);

%% 2. DESCRIPTORES ESTADÍSTICOS POR SUBPOBLACIÓN
% Función auxiliar para calcular todos los descriptores requeridos
calcDescriptores = @(x) [numel(x), mean(x), median(x), mode(x), ...
                         var(x, 0), std(x, 0), (std(x, 0)/mean(x))*100];

nombresMetricas = {'N', 'Media', 'Mediana', 'Moda', 'Varianza', 'Desv_Estandar', 'CV_Pct'};

% 2A. Segmentación por Biotipo
[G_bio, nomBio] = findgroups(T_limpia.Biotipo);
matBio = splitapply(calcDescriptores, h, G_bio);
TablaBio = array2table(matBio, 'VariableNames', nombresMetricas, 'RowNames', cellstr(nomBio));

% 2B. Segmentación por Operador
[G_op, nomOp] = findgroups(T_limpia.Operador);
matOp = splitapply(calcDescriptores, h, G_op);
TablaOp = array2table(matOp, 'VariableNames', nombresMetricas, 'RowNames', cellstr(nomOp));

% 2C. Segmentación por Categoría (Urbano / Rural)
[G_cat, nomCat] = findgroups(T_limpia.categoria);
matCat = splitapply(calcDescriptores, h, G_cat);
TablaCat = array2table(matCat, 'VariableNames', nombresMetricas, 'RowNames', cellstr(nomCat));

fprintf('=== 2A. DESCRIPTORES POR BIOTIPO ===\n'); disp(TablaBio);
fprintf('=== 2B. DESCRIPTORES POR OPERADOR ===\n'); disp(TablaOp);
fprintf('=== 2C. DESCRIPTORES POR CATEGORÍA ===\n'); disp(TablaCat);

%% 3. MEDIDAS DE POSICIÓN (CUARTILES Y DECILES) Y VISUALIZACIÓN
cuartiles = quantile(h, [0.25, 0.50, 0.75]);
deciles   = quantile(h, 0.10:0.10:0.90);

fprintf('=== 3. MEDIDAS DE POSICIÓN GLOBALES ===\n');
fprintf('Cuartiles [Q1, Q2, Q3]: %.2f m, %.2f m, %.2f m\n', cuartiles);
fprintf('Deciles [D1..D9]: '); fprintf('%.2f ', deciles); fprintf('m\n');

% --- FIGURA 1: Diagramas de caja comparativos ---
figure('Name', 'Diagramas de Caja Comparativos', 'Color', 'w', 'Position', [100 100 1200 450]);

subplot(1, 3, 1);
idxPrincipales = ismember(T_limpia.Biotipo, categorical(["arbol", "palma"]));
boxchart(removecats(T_limpia.Biotipo(idxPrincipales)), h(idxPrincipales), 'BoxFaceColor', [0.18 0.55 0.34]);
title('Altura por Biotipo Principal'); ylabel('Altura total (m)'); grid on;

subplot(1, 3, 2);
boxchart(T_limpia.Operador, h, 'BoxFaceColor', [0.20 0.45 0.70]);
title('Altura por Operador'); ylabel('Altura total (m)'); grid on;

subplot(1, 3, 3);
boxchart(T_limpia.categoria, h, 'BoxFaceColor', [0.80 0.45 0.20]);
title('Altura por Categoría de Suelo'); ylabel('Altura total (m)'); grid on;

% --- FIGURA 2: Composición de especies, biotipos y participación por operador ---
figure('Name', 'Composición Categórica del Inventario', 'Color', 'w', 'Position', [120 120 1300 450]);

% Panel A: Top 10 especies (excluyendo 'no reportado')
subplot(1, 3, 1);
espValidas = T_limpia.('Nombre común')(T_limpia.('Nombre común') ~= categorical("no reportado"));
[conteoEsp, nomEsp] = groupcounts(espValidas);
[conteoOrden, idxOrd] = sort(conteoEsp, 'descend');
top10Conteo = conteoOrden(1:10);
top10Nom    = nomEsp(idxOrd(1:10));
barh(categorical(top10Nom, flip(top10Nom)), top10Conteo, 'FaceColor', [0.18 0.55 0.34]);
title('Top 10 Especies Reportadas'); xlabel('Número de individuos'); grid on;

% Panel B: Distribución por Biotipo
subplot(1, 3, 2);
[conteoBio, catBio] = groupcounts(T_limpia.Biotipo);
bar(catBio, conteoBio, 'FaceColor', [0.25 0.50 0.65]);
set(gca, 'YScale', 'log'); % Escala logarítmica para visualizar biotipos minoritarios
title('Distribución por Biotipo (Escala Log)'); ylabel('Cantidad de individuos'); grid on;

% Panel C: Gráfico de sectores por Operador
subplot(1, 3, 3);
[conteoOp, catOp] = groupcounts(T_limpia.Operador);
pie(conteoOp, string(catOp) + " (" + string(round(conteoOp/N*100, 1)) + "%)");
title('Participación por Operador');