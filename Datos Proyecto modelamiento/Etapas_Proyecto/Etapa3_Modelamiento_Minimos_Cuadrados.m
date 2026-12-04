%% ========================================================================
%  ETAPA 3: MODELAMIENTO Y CORRELACIÓN POR MÍNIMOS CUADRADOS
%  Lee la tabla depurada generada por 'Script_Maestro_Corregimiento.m'
%  ========================================================================
clear; clc; close all;

%% 0. Carga de la base limpia desde la misma carpeta del script
carpetaScript = fileparts(mfilename('fullpath'));
archivoLimpio = fullfile(carpetaScript, 'Inventario_Arbolado_Cartagena_Limpio.csv');

opts = detectImportOptions(archivoLimpio);
opts.VariableNamingRule = 'preserve';
T_limpia = readtable(archivoLimpio, opts);

%% 1. CONSTRUCCIÓN DE VARIABLES AGRUPADAS POR ZONA GEOGRÁFICA
% Identificar individuos inspeccionados (sin 'no reportado' en fitosanitarias)
copa  = string(T_limpia.('Estado de la copa'));
fuste = string(T_limpia.('Estado del fuste / estipe'));
raiz  = string(T_limpia.('Estado de las raíces'));

esInspeccionado = (copa ~= "no reportado") & ...
                  (fuste ~= "no reportado") & ...
                  (raiz ~= "no reportado");

tieneAfectacion = (copa == "con afectaciones") | ...
                  (fuste == "con afectaciones") | ...
                  (raiz == "con afectaciones");

h = T_limpia.('Altura total (en metros)');
zonas = unique(T_limpia.Zona);
nZonas = numel(zonas);

h_prom    = zeros(nZonas, 1);
pct_afect = zeros(nZonas, 1);
N_total   = zeros(nZonas, 1);
N_insp    = zeros(nZonas, 1);
N_afect   = zeros(nZonas, 1);

for i = 1:nZonas
    z = zonas(i);
    idxZ = (T_limpia.Zona == z);
    idxZ_insp = idxZ & esInspeccionado;
    
    N_total(i)   = sum(idxZ);
    h_prom(i)    = mean(h(idxZ));
    N_insp(i)    = sum(idxZ_insp);
    N_afect(i)   = sum(idxZ_insp & tieneAfectacion);
    pct_afect(i) = (N_afect(i) / N_insp(i)) * 100;
end

TablaZonas = table(zonas, N_total, round(h_prom, 4), N_insp, N_afect, round(pct_afect, 4), ...
    'VariableNames', {'Zona', 'N_Total', 'Altura_Promedio_m', ...
                      'N_Inspeccionados', 'N_Afectados', 'Pct_Afectaciones'});

fprintf('=== 1. VARIABLES AGRUPADAS POR ZONA GEOGRÁFICA ===\n');
disp(TablaZonas);

%% 2. AJUSTE LINEAL Y CUADRÁTICO MEDIANTE ECUACIÓN NORMAL MATRICIAL
% Variable independiente x: altura promedio (m)
% Variable dependiente y: porcentaje de individuos con afectaciones (%)
x = h_prom;
y = pct_afect;

% --- Modelo Lineal: y = a0 + a1*x ---
X_lin = [ones(nZonas, 1), x];
a_lin = (X_lin' * X_lin) \ (X_lin' * y); % Equivalente numéricamente estable a inv(X'*X)*X'*y
% Si deseas escribir explícitamente la inversa como en la ecuación (6):
% a_lin = inv(X_lin' * X_lin) * (X_lin' * y);
y_hat_lin = X_lin * a_lin;

% --- Modelo Cuadrático: y = a0 + a1*x + a2*x^2 ---
X_cuad = [ones(nZonas, 1), x, x.^2];
a_cuad = (X_cuad' * X_cuad) \ (X_cuad' * y);
% Forma explícita: a_cuad = inv(X_cuad' * X_cuad) * (X_cuad' * y);
y_hat_cuad = X_cuad * a_cuad;

%% 3. EVALUACIÓN DEL AJUSTE (R^2 Y COEFICIENTE DE CORRELACIÓN r)
SS_tot      = sum((y - mean(y)).^2);
SS_res_lin  = sum((y - y_hat_lin).^2);
SS_res_cuad = sum((y - y_hat_cuad).^2);

R2_lin  = 1 - (SS_res_lin / SS_tot);
r_lin   = sign(a_lin(2)) * sqrt(R2_lin); % Coeficiente de correlación lineal de Pearson

R2_cuad = 1 - (SS_res_cuad / SS_tot);
R_cuad  = sqrt(R2_cuad);                 % Coeficiente de correlación múltiple

fprintf('=== 2 y 3. RESULTADOS DE REGRESIÓN MATRICIAL ===\n');
fprintf('--- Modelo Lineal: y = a0 + a1*x ---\n');
fprintf('Vector a_lin  = [%.4f; %.4f]\n', a_lin(1), a_lin(2));
fprintf('Ecuación:       y = %.4f - %.4f*x\n', a_lin(1), abs(a_lin(2)));
fprintf('R^2 (Lineal):   %.4f (%.2f%%)\n', R2_lin, R2_lin*100);
fprintf('r (Pearson):    %.4f\n\n', r_lin);

fprintf('--- Modelo Cuadrático: y = a0 + a1*x + a2*x^2 ---\n');
fprintf('Vector a_cuad = [%.4f; %.4f; %.4f]\n', a_cuad(1), a_cuad(2), a_cuad(3));
fprintf('Ecuación:       y = %.4f - %.4f*x + %.4f*x^2\n', a_cuad(1), abs(a_cuad(2)), a_cuad(3));
fprintf('R^2 (Cuadrático): %.4f (%.2f%%)\n', R2_cuad, R2_cuad*100);
fprintf('R (Múltiple):     %.4f\n', R_cuad);

%% 4. VISUALIZACIÓN COMPARATIVA DE AMBOS AJUSTES
x_grid = linspace(min(x) - 0.2, max(x) + 0.2, 200)';
y_grid_lin  = [ones(size(x_grid)), x_grid] * a_lin;
y_grid_cuad = [ones(size(x_grid)), x_grid, x_grid.^2] * a_cuad;

figure('Name', 'Regresión por Mínimos Cuadrados por Zona', 'Color', 'w', 'Position', [150 150 900 500]);
scatter(x, y, 70, [0.15 0.45 0.65], 'filled', 'DisplayName', 'Zonas geográficas (n = 20)');
hold on;
plot(x_grid, y_grid_lin, '--', 'Color', [0.85 0.33 0.10], 'LineWidth', 2, ...
     'DisplayName', sprintf('Ajuste Lineal (R^2 = %.4f)', R2_lin));
plot(x_grid, y_grid_cuad, '-', 'Color', [0.18 0.55 0.34], 'LineWidth', 2.2, ...
     'DisplayName', sprintf('Ajuste Cuadrático (R^2 = %.4f)', R2_cuad));

% Etiquetar cada punto con su número de Zona
text(x + 0.04, y, "Z" + string(zonas), 'FontSize', 8, 'Color', [0.2 0.2 0.2]);

xlabel('Altura promedio por zona (m)');
ylabel('Porcentaje de individuos con afectaciones (%)');
title('Regresión Lineal vs. Cuadrática: Altura Promedio vs. Afectaciones Fitosanitarias');
legend('Location', 'northeast');
grid on; ylim([0 70]);