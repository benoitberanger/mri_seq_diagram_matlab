%% Init

close all
clear
clc

% motsly for time axis scaling
pulse_dur = 1;
grad_dur = 2;
TE = 5; % this places ADC middle (and RF middle if needed)
TR = 10;


%% Create the diagram object
% "channel" types are {'RF', 'G_SS', 'G_PE', 'G_RO', 'ADC'}. Each channe is one curve container.
%
% Gradients are seperated into "logical" axis : slice selective, phase encoding, readout

% Create diagram object
% This object will contain all the information
% All rf, gradient, adc objects are also objects, contained in a diagram
DIAGRAM = mrisd.diagram('bSSFP');


%% Create each graphic element and set their paramters except position in time

% Create RF excitation
RF = DIAGRAM.add_rf_pulse('RF').set_type('rect').set_flip_angle(90);

% Create ADC
ADC = DIAGRAM.add_adc('ADC');

% Create 3D encoding Gradient "setter" & "rewider"
G_3Dset = DIAGRAM.add_gradient_slice_selection('G_3Dset').set_n_lines(3);
G_3Drew = DIAGRAM.add_gradient_slice_selection('G_3Drew').set_n_lines(G_3Dset.n_lines).set_magnitude(-1);

% Create PhaseEncoding Gradient "setter" & "rewinder"
G_PEset = DIAGRAM.add_gradient_phase_encoding('G_PEset').set_n_lines(5);
G_PErew = DIAGRAM.add_gradient_phase_encoding('G_PErew').set_n_lines(G_PEset.n_lines).set_magnitude(-1);

% Create ReadOut gradient "prephase"
G_ROpre = DIAGRAM.add_gradient_readout('G_ROpre').set_magnitude(-1);
G_ROrew = DIAGRAM.add_gradient_readout('G_ROrew').set_magnitude(-1);

% Create ReadOut gradient for ADC
G_ROadc = DIAGRAM.add_gradient_readout('G_ROadc');

% Create Echo, that will be placed inside the ADC
ECHO = DIAGRAM.add_echo('ECHO');

annot_TE = DIAGRAM.add_annotation('TE');
nextRF = DIAGRAM.add_rf_pulse('nextRF').set_type(RF.type).set_flip_angle(RF.flip_angle).set_magnitude(RF.magnitude);
annot_TR = DIAGRAM.add_annotation('TR');


%% Timings
%
% Each element (rf_pulse, gradient, adc) have 4 timing values :
% - onset
% - middle (default : duration/2)
% - offset
% - duration (default : offset-onset)
%
% And gradients have also :
% - dur_ramp_up
% - dur_flattop
% - dur_ramp_down  (duration = dur_ramp_up + dur_flattop + dur_ramp_down)
%

% Place the main objects, used to define TE, TE/2, ...

RF.set_as_initial_element(pulse_dur); % set duration(use input argument), .onset = 0, ...
ADC.set_duration(grad_dur).set_middle_using_TRTE(RF.middle + TE);
ECHO.set_using_ADC(ADC);

% Now place gradients

G_ROadc.set_flattop_on_adc(ADC);
G_ROpre.set_moment(G_ROadc.get_prephase_moment()).set_offset_at_elem_onset(G_ROadc);
G_ROrew.set_moment(G_ROadc.get_prephase_moment()).set_onset_at_elem_offset(G_ROadc);

G_PEset.set_total_duration(grad_dur).set_offset_at_elem_offset(G_ROpre);
G_PErew.set_total_duration(grad_dur).set_onset_at_elem_onset(G_ROrew);

G_3Dset.set_total_duration(grad_dur).set_offset_at_elem_offset(G_ROpre);
G_3Drew.set_total_duration(grad_dur).set_onset_at_elem_onset(G_ROrew);

% for TR visualization :

annot_TE.set_onset_and_duration(RF.middle, TE);
nextRF.set_duration(RF.duration).set_middle_using_TRTE(RF.middle + TR);
annot_TR.set_onset_and_duration(RF.middle, TR);


%% Now we draw
% Many checks will be performed in the .draw(), asserions should help filling missing informations.

DIAGRAM.Draw();

% save the fig :
% DIAGRAM.save_fig('diagram_bSSFP_3D_NSel.png')
% DIAGRAM.save_fig('diagram_bSSFP_3D_NSel.svg')
