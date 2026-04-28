function[Hcanyon,LEcanyon,ra_canyon,HumidityCan]=HeatFlux_canyon( ...
    TemperatureC,Gemeotry_m,MeteoData,ParVegTree,ParTree,FractionsGround)

% OUTPUT
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Hcanyon            = sensible heat of canyon air (W/m^2)
% LEcanyon           = latent heat of canyon air (W/m^2)
% ra_canyon          = aerodynamic resistance canyon to atmosphere [s/m]

% INPUT
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Zatm               = Atmospheric reference height [m]
% Tatm               = Air temperature at atmospheric reference level [K]
% Uatm               = Wind speed at atmospheric reference level [m/s]
% Pre                = air pressure [Pa]
% T_canyon           = Temperature of canyon air [K]
% q_canyon           = Specific humidity of canyon air []

Timp        = TemperatureC(1,1);
Tbare       = TemperatureC(1,2);
Tveg        = TemperatureC(1,3);
T_canyon    = TemperatureC(1,9);
q_canyon    = TemperatureC(1,10);

H           = Gemeotry_m.Height_canyon;
W           = Gemeotry_m.Width_canyon;
Wroof       = Gemeotry_m.Width_roof;
Htree       = Gemeotry_m.Height_tree;
R_tree      = Gemeotry_m.Radius_tree;
Kopt        = ParVegTree.Kopt;
LAI_t       = ParVegTree.LAI;
trees       = ParTree.trees;

Zatm        = MeteoData.Zatm;
Tatm        = MeteoData.Tatm;
Uatm        = MeteoData.Uatm;
Pre         = MeteoData.Pre;
q_atm       = MeteoData.q_atm;
ea          = MeteoData.ea;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Atmospheric properties
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
cp_atm   = 1005 + (((Tatm-273.15)+23.15)^2)/3364;      % [J/kg K]
rho_atm  = (Pre/(287.04*Tatm))*(1-(ea/Pre)*(1-0.622)); % [kg/m^3]
L_heat   = 1000*(2501.3 - 2.361*(Tatm-273.15));        % [J/kg]

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Canyon humidity
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
esat_T_canyon = 611*exp(17.27*(T_canyon-273.16)/(237.3+(T_canyon-273.16)));
qsat_T_canyon = (0.622*esat_T_canyon)/(Pre-0.378*esat_T_canyon);
e_T_canyon    = q_canyon*Pre/(0.622+0.378*q_canyon);
rel_hum_canyon = e_T_canyon/esat_T_canyon;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Representative ground temperature for LES buoyancy correction
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
fg_sum = FractionsGround.fimp + FractionsGround.fbare + FractionsGround.fveg;

if fg_sum > 0
    Tground_rep = Timp;
else
    Tground_rep = T_canyon;
end

% 如果你只想测试纯地面不透水温度，也可以改成：
% Tground_rep = Timp;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Calculation of structural parameters and wind profile in the city
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
[dcan,zomcan,~,~,~] = resistance_functions.WindProfile_Canyon( ...
    H,Htree,R_tree,W,Wroof,Kopt,LAI_t,Zatm,Uatm,H,trees,1.5,0.01);

zom_town = zomcan;
zoh_town = zom_town/10;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Keep original canyon-to-atmosphere definition:
%   Ta = Tatm
%   Ts = Tcanyon
% Only use Tground_rep in LES-based branch via Tsurface_override
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
ra = resistance_functions.Aerodynamic_Resistence( ...
    Tatm-273.15, ...         % Ta: atmospheric reference air temperature [°C]
    T_canyon-273.15, ...     % Ts: canyon air temperature [°C]
    Pre/100, ...
    Zatm, ...
    dcan, ...
    zom_town, ...
    zoh_town, ...
    Uatm, ...
    ea, ...
    e_T_canyon, ...
    Tground_rep-273.15);     % Tsurface_override: representative ground temperature [°C]

ra_canyon = ra;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Fluxes from canyon air to atmosphere
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
Hcanyon  = cp_atm*rho_atm*(T_canyon-Tatm)./ra;
Ecanyon  = rho_atm*(q_canyon-q_atm)./ra;
LEcanyon = L_heat*Ecanyon;

HumidityCan.CanyonRelative     = rel_hum_canyon;
HumidityCan.CanyonSpecific     = q_canyon;
HumidityCan.CanyonVapourPre    = e_T_canyon;
HumidityCan.CanyonRelativeSat  = 1;
HumidityCan.CanyonSpecificSat  = qsat_T_canyon;
HumidityCan.CanyonVapourPreSat = esat_T_canyon;
end