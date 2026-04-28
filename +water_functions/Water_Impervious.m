function [q_runon_imp,In_imp,dIn_imp_dt,Lk_imp,WBalance_In_imp]=...
	Water_Impervious(Rain,Runon_tm1,E_imp,In_imp_tm1,dth,row,In_max_imp,K_imp)

%% OUTPUTS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% q_runon_imp	=	Runoff [mm/h]
% In_imp		=	Interception [mm]
% dIn_imp_dt	=	Change in interception [mm]
% Lk_imp		=	Leakage from impervious area [mm/h]

%% INPUTS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Rain			=	precipitaiton [mm]
% E_imp			=	evaporation from impervious surfaces [kg/m^2 s]
% In_imp_tm1	=	Interception from previous time step [mm]
% dth			=	calculation time step [h]
% row			=	density of water [kg/m^3]
% In_max_imp	=	Maximum interception capacity of urban area [mm]
% K_imp			=	Hydraulic conductivity of impervious area [mm/h]

%% URBAN LANDSCAPE INTERCEPTION
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
Rain				=	Rain + Runon_tm1;
In_imp				=	In_imp_tm1 + Rain - E_imp*dth*3600*1000/row;			% [mm]
Lk_imp				=	min(K_imp,In_imp/dth);									% [mm/h] Leakage from impervious area 
In_imp				=	In_imp_tm1 + Rain - E_imp*dth*3600*1000/row-Lk_imp*dth;	% [mm]
q_runon_imp			=	(In_imp -In_max_imp)*(In_imp>In_max_imp)/dth;			% [mm/h]
In_imp				=	In_imp -(In_imp -In_max_imp)*(In_imp>In_max_imp);		% [mm]
dIn_imp_dt			=	In_imp-In_imp_tm1;										% [mm]

% Volume Balance check
WBalance_In_imp		=	Rain - E_imp*dth*3600*1000/row - q_runon_imp - Lk_imp - dIn_imp_dt;


