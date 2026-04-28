%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   Subfunction  Aerodynamic Resistence     %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%REFERENCES %%   - Mascart et al., 1995 --- Noilhan and Mafhouf 1996 ---
%%Kot and Song 1998 --- Bertoldi et al., 2004 ---
%%% Liu et al., 2007
%[Van den Hurk Holstag 1997]
%[Louis (1979)] [Mascart et al., 1995]  [Dyer 1974]
%%%% [ Businger et al., 1971] [Beljaars and Holstag (1991)]
%[Abdella and McFarlane 1996] [Garrat 1992]
% [Su 2002]

function[ra]=Aerodynamic_Resistence(Ta,Ts,Pre,zatm,disp_h,zom,zoh,Ws,ea,es,Tsurface_override)

%%% INPUTS
% Ta = air temperature [°„C]
% Ts = surface temperature [°„C]
%
% For canyon-to-atmosphere in original UT&C:
%   Ta = atmospheric reference air temperature
%   Ts = canyon air temperature
%
% Tsurface_override:
%   optional representative hot surface temperature [°„C]
%   here recommended to use GROUND temperature
%   only used inside LES-based buoyancy correction branch

Pre = Pre * 100;   % pressure [Pa]
u   = Ws;          % [m/s] wind speed
z   = zatm - disp_h;

if nargin < 11 || isempty(Tsurface_override) || isnan(Tsurface_override)
    Tsurface_override = Ts;
end

%%% OUTPUT
%%% ra % [s/m] aerodynamic resistance for heat flux

%%% PARAMETERS
g     = 9.81;       % [m/s^2]
P_Ref = 100000;     % [Pa]
Rd    = 287.05;     % [J/kg K]
cp    = 1005 + ((Ta + 23.15)^2)/3364;   % [J/kg K]
k     = 0.4;        % Von Karman constant

%%% Potential temperature
Oa = (Ta + 273.15) * (Pre / P_Ref)^-(Rd / cp);   % air potential temperature [K]
Os = (Ts + 273.15) * (Pre / P_Ref)^-(Rd / cp);   % surface potential temperature [K]

%%% Virtual potential temperature
if isnan(es) == 1
    Ova = Oa;
    Ovs = Os;
else
    alpha = 1;
    Ova = Oa * Pre ./ (Pre - 0.378 * ea);         % virtual potential temperature air [K]
    Ovs = Os * Pre ./ (Pre - 0.378 * alpha * es); % virtual potential temperature surface [K]
end

%%%%%%%%%%%%%%%%%%
%%% Richardson Number calculation
f2 = ((1 - zom / z)^2) / (1 - zoh / z);  % adjustment factor
Ri = -f2 * ((g * z * (Ovs - Ova)) / (0.5 * (Ovs + Ova) * u^2));
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

ANS = 1;  % Approximate Solution

if ANS == 1
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Original aerodynamic resistance parameterization
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    mu  = log(zom / zoh);
    ph  = 0.5802 - 0.1571 * mu + 0.0327 * (mu^2) - 0.0026 * (mu^3);
    Chs = 3.2165 + 4.3431 * mu + 0.5360 * (mu^2) - 0.0781 * (mu^3);

    Cdn = (k^2) / ((log(z / zom))^2);   % neutral transport coefficient
    Ch  = 15 * Chs * Cdn * ((z / zoh)^ph) * (log(z / zom) / log(z / zoh));

    % Stability factor evaluation
    if Ri <= 0
        FH = (1 - (15 * Ri / (1 + Ch * sqrt(abs(Ri))))) * (log(z / zom) / log(z / zoh));
    else
        FH = (1 / (1 + 15 * Ri * sqrt(1 + 5 * Ri))) * (log(z / zom) / log(z / zoh));
    end

    CH = FH * Cdn;
    ra_original = 1 / (CH * u);   % original aerodynamic resistance [s/m]
    ra = ra_original;

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % LES-based buoyancy correction
    % Final target: ra_les = 1 / Ue
    %
    % IMPORTANT:
    % Keep original Ta/Ts definition unchanged for original ra.
    % Use Tsurface_override only inside this LES branch.
    %
    % Recommended here:
    %   Tsurface_override = ground temperature
    %   dT = Tground - Tcanyon = Tsurface_override - Ts
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    % ===== activation thresholds =====
    u_activate_max  = 3.7854;   % only weak-wind regime
    dT_activate_min = 0.5;    % minimum buoyancy signal

    if (u < u_activate_max)

        % ===== buoyancy temperature difference =====
        % ground temperature - canyon air temperature
        dT = Tsurface_override - Ts;

        if (dT > dT_activate_min)

            % ===== physical parameters =====
            beta_buoy = 0.00333;  % [1/K]
            k_thermal = 0.026;    % [W/m/K]
            nu_air    = 1.5e-5;   % [m^2/s]
            alpha_air = 2.2e-5;   % [m^2/s]

            % ===== characteristic length =====
            % Use effective exchange depth; stable and generic
            D_buoy = 78;

            % ===== air properties based on canyon air =====
            Tair_K  = Ts + 273.15;
            rho_air = Pre ./ (287.05 * Tair_K);
            cp_air  = 1005 + ((Ts + 23.15)^2) / 3364;

            % ===== compute Uc =====
            term1 = (0.15 * k_thermal / (rho_air * cp_air))^(1/3);
            term2 = (g * beta_buoy)^(4/9);
            term3 = (nu_air * alpha_air)^(1/9);
            term4 = D_buoy^(1/3);
            term5 = dT^(4/9);

            Uc = term1 * (term2 / term3) * term4 * term5;

            if u > 0
                Uc_over_U = Uc / u;
            else
                Uc_over_U = 0;
            end

            % ===== LES fitted Ue/U bridge =====
            threshold_Uc_over_U = 0.403;

            coeff1_a   = 0.0133;
            coeff1_b   = 0.1797;
            coeff1_exp = 2.3330;

            coeff2_a   = -0.0243;
            coeff2_b   = 0.1448;

            if Uc_over_U <= threshold_Uc_over_U
                Ue_over_U = coeff1_a + coeff1_b * (Uc_over_U ^ coeff1_exp);
            else
                Ue_over_U = coeff2_a + coeff2_b * Uc_over_U;
            end

            Ue = Ue_over_U * u;
            Ue = max(Ue, 0);

            % optional protection against unrealistically large exchange
            Ue_max = 3.0;
            Ue = min(Ue, Ue_max);

            if Ue > 0
                ra = 1 / max(Ue, 1e-6);
            end
        end
    end

else
    if Ta == Ts
        ra = (1 / ((k^2) * u)) * (log(z / zom)) * (log(z / zoh));
    else
        if Ri > 0
            LANp = 2;    % Stable condition
        else
            LANp = -2;   % Unstable condition
        end

        [LAN,us] = fzero(@Obukhov_length, LANp, [], z, zom, zoh, u, Ta, Ova, Ovs, k, g);

        [Fih_z, Fim_z]     = Businger_stability_functions(z / LAN);
        [Fih_zom, Fim_zom] = Businger_stability_functions(zom / LAN);
        [Fih_zoh, Fim_zoh] = Businger_stability_functions(zoh / LAN);

        ra = (1 / (u * k^2)) * ((log(z / zom) - Fim_z + Fim_zom) * (log(z / zoh) - Fih_z + Fih_zoh));
    end
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    function[LAN_d,us]=Obukhov_length(LAN,z,zom,zoh,u,Ta,Oa,Os,k,g)
        Pr = 1;

        [Fih_z, Fim_z]     = Businger_stability_functions(z / LAN);
        [Fih_zom, Fim_zom] = Businger_stability_functions(zom / LAN);
        [Fih_zoh, Fim_zoh] = Businger_stability_functions(zoh / LAN);

        us  = (k * u) / ((log(z / zom) - Fim_z + Fim_zom));
        Oss = (k * (Pr^-1) * (Oa - Os)) / ((log(z / zoh) - Fih_z + Fih_zoh));

        LAN_2 = ((us^2) * (Ta + 273.15)) / (k * g * Oss);
        LAN_d = LAN - LAN_2;
    end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    function[Fih,Fim]=Businger_stability_functions(y)
        if y > 0
            % Stable Condition
            a = 1; b = 0.667; c = 5; d = 0.35;
            Fim = -(a * y + b * (y - c / d) .* exp(-d * y) + b * c / d);
            Fih = -( ((1 + 2 * a * y / 3)^1.5) + b * (y - c / d) .* exp(-d * y) + (b * c / d - 1) );
        else
            % Unstable Condition
            G = 16;
            x = (1 - G * y)^(1/4);
            Fim = log((0.5 * (1 + x^2)) .* ((0.5 * (1 + x))^2)) - 2 * atan(x) + pi / 2;
            Fih = 2 * log((0.5 * (1 + x^2)));
        end
    end
end