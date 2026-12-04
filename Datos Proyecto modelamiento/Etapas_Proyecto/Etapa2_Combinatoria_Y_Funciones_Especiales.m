%% ========================================================================
%  ETAPA 2: MODELAMIENTO PROBABILÍSTICO, COMBINATORIO Y FUNCIONES ESPECIALES
%  Requiere tener cargada la tabla depurada 'T_limpia' (253,887 x 15)
%  ========================================================================

%% 1. PROBABILIDAD CLÁSICA Y CONDICIONAL
% Aislamiento de registros "no reportado" en las tres variables fitosanitarias
copa  = string(T_limpia.('Estado de la copa'));
fuste = string(T_limpia.('Estado del fuste / estipe'));
raiz  = string(T_limpia.('Estado de las raíces'));

idxInspeccionados = (copa ~= "no reportado") & ...
                     (fuste ~= "no reportado") & ...
                     (raiz ~= "no reportado");

T_insp = T_limpia(idxInspeccionados, :);
N_insp = height(T_insp);

% Definición de eventos en el espacio muestral inspeccionado
esSanoTotal = (string(T_insp.('Estado de la copa')) == "sano") & ...
              (string(T_insp.('Estado del fuste / estipe')) == "sano") & ...
              (string(T_insp.('Estado de las raíces')) == "sano");

tieneAfectacion = (string(T_insp.('Estado de la copa')) == "con afectaciones") | ...
                  (string(T_insp.('Estado del fuste / estipe')) == "con afectaciones") | ...
                  (string(T_insp.('Estado de las raíces')) == "con afectaciones");

P_Sano_Global  = sum(esSanoTotal) / N_insp;
P_Afect_Global = sum(tieneAfectacion) / N_insp;

fprintf('=== 1. PROBABILIDAD CLÁSICA Y CONDICIONAL ===\n');
fprintf('Espacio muestral inspeccionado (N_insp): %d individuos\n', N_insp);
fprintf('P(Sano integral): %.4f (%.2f%%)\n', P_Sano_Global, P_Sano_Global*100);
fprintf('P(Con afectaciones): %.4f (%.2f%%)\n\n', P_Afect_Global, P_Afect_Global*100);

% Unificación de etiquetas equivalentes en Tipo de área urbana
areaRaw = string(T_insp.('Tipo de área en donde se ubica el individuo:'));
areaNorm = replace(areaRaw, ...
    ["infra_vial", "area_publica", "espacio_privado"], ...
    ["infraestructura vial", "area publica", "espacio privado"]);

areasObjetivo = ["infraestructura vial", "area publica", "espacio privado"];
for i = 1:numel(areasObjetivo)
    ar = areasObjetivo(i);
    idxAr = (areaNorm == ar);
    nAr   = sum(idxAr);
    pS_Ar = sum(esSanoTotal(idxAr)) / nAr;
    pA_Ar = sum(tieneAfectacion(idxAr)) / nAr;
    fprintf('Área: %-22s | N = %6d | P(Sano|Área) = %.4f | P(Afect|Área) = %.4f\n', ...
            ar, nAr, pS_Ar, pA_Ar);
end

%% 2. CONTEO COMBINATORIO Y APROXIMACIÓN DE STIRLING (Ec. 4)
% Zona crítica: Zona 17 presenta la mayor tasa de afectación (58.54%, 4,903 afectados).
% Para evitar desbordamiento de punto flotante en factorial(n) (límite double: 170!),
% se selecciona una submuestra de inspección crítica de n = 150 individuos y k = 10.
n = 150;
k = 10;

% Cálculo factorial exacto: C(n,k) = n! / (k! * (n-k)!)
C_exacto = factorial(n) / (factorial(k) * factorial(n - k));

% Aproximación de Stirling (Ec. 4): m! ≈ sqrt(2*pi*m) * (m/e)^m
stirling = @(m) sqrt(2 * pi * m) .* ((m ./ exp(1)) .^ m);
C_stirling = stirling(n) / (stirling(k) * stirling(n - k));

errorRelativoPct = abs(C_exacto - C_stirling) / C_exacto * 100;

fprintf('\n=== 2. CONTEO COMBINATORIO Y STIRLING (n=%d, k=%d) ===\n', n, k);
fprintf('Combinaciones exactas (factorial):   %.10e\n', C_exacto);
fprintf('Aproximación de Stirling (Ec. 4):    %.10e\n', C_stirling);
fprintf('Error relativo porcentual:           %.6f%%\n', errorRelativoPct);

%% 3. INTEGRAL GAUSSIANA VS. FRECUENCIA EMPÍRICA DE ALTURA
h = T_limpia.('Altura total (en metros)');
mu    = mean(h);
sigma = std(h); % Desviación estándar muestral (N-1)

% Definición de la función densidad Gaussiana
f_gauss = @(x) (1 ./ (sigma * sqrt(2 * pi))) .* exp(-0.5 * ((x - mu) ./ sigma).^2);

% Evaluación numérica en el rango de interés h in [5.0 m, 10.0 m]
a = 5.0;
b = 10.0;
P_teorica_gauss = integral(f_gauss, a, b);

% Frecuencia relativa real observada en los datos
P_empirica_real = sum(h >= a & h <= b) / numel(h);

fprintf('\n=== 3. INTEGRAL GAUSSIANA DE ALTURA ===\n');
fprintf('Media muestral (mu):                 %.4f m\n', mu);
fprintf('Desviación estándar (sigma):         %.4f m\n', sigma);
fprintf('Probabilidad teórica [5m, 10m]:      %.4f (%.2f%%)\n', P_teorica_gauss, P_teorica_gauss*100);
fprintf('Frecuencia real observada [5m, 10m]: %.4f (%.2f%%)\n', P_empirica_real, P_empirica_real*100);
fprintf('Diferencia absoluta:                 %.2f puntos porcentuales\n', abs(P_teorica_gauss - P_empirica_real)*100);

%% 4. VALIDACIÓN CON FUNCIONES ESPECIALES GAMMA Y BETA (Ec. 5)
% Relación analítica: Gamma(m) = (m - 1)!  =>  m! = Gamma(m + 1)
C_gamma = gamma(n + 1) / (gamma(k + 1) * gamma(n - k + 1));

% Relación con la función Beta: B(x, y) = Gamma(x)*Gamma(y) / Gamma(x + y)
% Por lo tanto: C(n, k) = 1 / ((n + 1) * B(k + 1, n - k + 1))
C_beta  = 1 / ((n + 1) * beta(k + 1, n - k + 1));

fprintf('\n=== 4. VALIDACIÓN CON GAMMA Y BETA (Ec. 5) ===\n');
fprintf('C(n,k) vía función Gamma:            %.10e\n', C_gamma);
fprintf('C(n,k) vía función Beta:             %.10e\n', C_beta);
fprintf('Error numérico |Exacto - Beta|:      %.3e\n', abs(C_exacto - C_beta));