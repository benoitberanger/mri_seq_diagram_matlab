%% Init

close all
clear
clc

% motsly for time axis scaling
pulse_dur = 1;
grad_dur = 2;
TE = 6; % this places ADC middle (and RF middle if needed)
TR = 12;


%% Create the diagram object
% "channel" types are {'RF', 'G_SS', 'G_PE', 'G_RO', 'ADC'}. Each channe is one curve container.
%
% Gradients are seperated into "logical" axis : slice selective, phase encoding, readout

% Create diagram object
% This object will contain all the information
% All rf, gradient, adc objects are also objects, contained in a diagram
DIAGRAM = mrisd.diagram('snapshot_CEST');


%% Create each graphic element and set their paramters except position in time

% Create RF pulse block
block_RF = DIAGRAM.add_block_rf_pulse('block_RF').generate_block();
% and its spoilers
Spoil_1 = DIAGRAM.add_gradient_slice_selection('Spoil_1');
Spoil_2 = DIAGRAM.add_gradient_phase_encoding ('Spoil_2');
Spoil_3 = DIAGRAM.add_gradient_readout        ('Spoil_3');
annot_Tsat = DIAGRAM.add_annotation('$T_{sat}$');

% Create RF excitation
RF = DIAGRAM.add_rf_pulse('RF').set_flip_angle(90);

% Create ADC
ADC = DIAGRAM.add_adc('ADC');

% Create SliceSelective Gradient "setter"
G_SSset = DIAGRAM.add_gradient_slice_selection('G_SSset');

% Create SliceSelective Gradient "rewinder"
G_SSrew = DIAGRAM.add_gradient_slice_selection('G_SSrew').set_magnitude(-1);

% Create PhaseEncoding Gradient "setter" & "rewinder"
G_PEset = DIAGRAM.add_gradient_phase_encoding('G_PEset').set_n_lines(5);
G_PErew = DIAGRAM.add_gradient_phase_encoding('G_PErew').set_n_lines(G_PEset.n_lines).set_magnitude(-1);

% Create PartitionEncoding Gradient "setter" & "rewinder"
G_PAset = DIAGRAM.add_gradient_slice_selection('G_PAset').set_n_lines(3);
G_PArew = DIAGRAM.add_gradient_slice_selection('G_PArew').set_n_lines(G_PAset.n_lines).set_magnitude(-1);

% Create ReadOut gradient "prephase"
G_ROpre = DIAGRAM.add_gradient_readout('G_ROpre').set_magnitude(-1);

% Create ReadOut gradient for ADC
G_ROadc = DIAGRAM.add_gradient_readout('G_ROadc');

% Create Echo, that will be placed inside the ADC
ECHO = DIAGRAM.add_echo('ECHO').set_asymmetry(0.5); % default = 0.5 (middle), range from 0 to 1

% Create SliceSpoiler gradient
G_Spoil = DIAGRAM.add_gradient_readout('G_Spoil');

annot_TE = DIAGRAM.add_annotation('TE');
nextRF   = DIAGRAM.add_rf_pulse('nextRF').set_flip_angle(RF.flip_angle).set_magnitude(RF.magnitude);
nextGSS  = DIAGRAM.add_gradient_slice_selection('nextGSS');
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

block_RF.set_as_initial_element(pulse_dur*4).update_block_elements();
Spoil_1.set_total_duration(grad_dur).set_onset_at_elem_offset(block_RF);
Spoil_2.set_total_duration(grad_dur).set_onset_at_elem_offset(block_RF);
Spoil_3.set_total_duration(grad_dur).set_onset_at_elem_offset(block_RF);
annot_Tsat.set_onset_and_duration(block_RF.onset, block_RF.duration);

G_SSset.set_total_duration(grad_dur).set_onset_at_elem_offset(Spoil_1);
RF.set_duration(G_SSset.dur_flattop).set_onset_at_grad_flattop(G_SSset);

ADC.set_duration(grad_dur).set_middle_using_TRTE(RF.middle + TE);
ECHO.set_using_ADC(ADC);
annot_TE.set_onset_and_duration(RF.middle, TE);

% for TR visualization :

nextRF.set_duration(RF.duration).set_middle_using_TRTE(RF.middle + TR);
nextGSS.set_flattop_on_rf(nextRF);
annot_TR.set_onset_and_duration(RF.middle, TR);


% Now place other objects

G_ROadc.set_flattop_on_adc(ADC);

G_SSrew.set_moment(G_SSset.get_rewind_moment()).set_onset_at_elem_offset(G_SSset);

G_PEset.set_total_duration(grad_dur).set_offset_at_elem_onset(G_ROadc);
G_PAset.set_total_duration(grad_dur).set_onset_at_elem_offset(G_SSrew);

G_ROpre.set_moment(G_ROadc.get_prephase_moment()).set_offset_at_elem_onset(G_ROadc);
G_Spoil.set_moment(G_ROadc.get_rewind_moment  ()).set_onset_at_elem_offset(G_ROadc);

G_PErew.set_total_duration(grad_dur).set_middle_using_TRTE(G_Spoil.offset);
G_PArew.set_total_duration(grad_dur).set_offset_at_elem_onset(nextGSS);


%% Now we draw
% Many checks will be performed in the .draw(), asserions should help filling missing informations.

DIAGRAM.Draw();

% save the fig :
% DIAGRAM.save_fig('diagram_snapshot_CEST.png')
% DIAGRAM.save_fig('diagram_snapshot_CEST.svg')
