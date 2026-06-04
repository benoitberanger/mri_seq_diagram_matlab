classdef block < mrisd.element

    properties (SetAccess = public)

        type  char     % use mrisd.block_type.[TAB] // controlled by a setter method
        color = struct % need to overload it (since its abstract)

        % block stuff
        epi      struct = struct('n_pe'   , 9);
        diff     struct = struct('n_pe'   , 9, 'n_diff_pgse', 6, 'n_diff_ogse',2);
        rf_pulse struct = struct('n_pulse', 3, 'n_dot' , 3);

    end % properties

    properties( SetAccess = protected )

        element_array = {} % adc, gradient, echo ...

    end % properties

    methods (Access = public)

        function self = update_block_elements(self)
            switch self.type
                case mrisd.block_type.epi
                    self.update_epi_elements();
                case mrisd.block_type.diff_pgse
                    self.update_diff_pgse_elements();
                case mrisd.block_type.diff_ogse
                    self.update_diff_ogse_elements();
                case mrisd.block_type.rf_pulse
                    self.update_rf_pulse_elements();
            end
        end % function

        function self = generate_block(self)
            switch self.type
                case mrisd.block_type.epi
                    self.generate_epi_block();
                case mrisd.block_type.diff_pgse
                    self.generate_diff_pgse_block();
                case mrisd.block_type.diff_ogse
                    self.generate_diff_ogse_block();
                case mrisd.block_type.rf_pulse
                    self.generate_rf_pulse_block();
            end
        end % function

    end % methods

    methods

        %------------------------------------------------------------------
        % SETTER

        function set.type(self, value)
            switch value
                case mrisd.block_type.epi
                    self.type = value;
                case mrisd.block_type.diff_pgse
                    self.type = value;
                case mrisd.block_type.diff_ogse
                    self.type = value;
                case mrisd.block_type.rf_pulse
                    self.type = value;
                otherwise
                    error('block %s does not exist', value)
            end % switch
        end % function

    end % methods

    methods (Access = protected)

        %------------------------------------------------------------------
        % block functions : diff_pgse

        function generate_diff_pgse_block(self)
            self.add_gradient_slice_selection([self.name '::G_Z']);
            self.add_gradient_phase_encoding ([self.name '::G_Y']);
            self.add_gradient_readout        ([self.name '::G_X']);
            % by default it is 'pulsed' gradients
        end % end

        function update_diff_pgse_elements(self)
            GX = self.get_elem([self.name '::G_X']);
            GY = self.get_elem([self.name '::G_Y']);
            GZ = self.get_elem([self.name '::G_Z']);
            GX.set_total_duration(self.duration);
            GY.set_total_duration(self.duration);
            GZ.set_total_duration(self.duration);
            GX.set_onset_and_duration(self.onset, self.duration);
            GY.set_onset_and_duration(self.onset, self.duration);
            GZ.set_onset_and_duration(self.onset, self.duration);
            GX.n_lines = self.diff.n_diff_pgse;
            GY.n_lines = self.diff.n_diff_pgse;
            GZ.n_lines = self.diff.n_diff_pgse;
            GX.shuffle_lines = true;
            GY.shuffle_lines = true;
            GZ.shuffle_lines = true;
        end % function

        %------------------------------------------------------------------
        % block functions : diff_ogse

        function generate_diff_ogse_block(self)
            GX = self.add_gradient_slice_selection([self.name '::G_Z']);
            GY = self.add_gradient_phase_encoding ([self.name '::G_Y']);
            GZ = self.add_gradient_readout        ([self.name '::G_X']);
            GX.set_shape('oscillating');
            GY.set_shape('oscillating');
            GZ.set_shape('oscillating');
        end % end

        function update_diff_ogse_elements(self)
            GX = self.get_elem([self.name '::G_X']);
            GY = self.get_elem([self.name '::G_Y']);
            GZ = self.get_elem([self.name '::G_Z']);
            GX.set_total_duration(self.duration);
            GY.set_total_duration(self.duration);
            GZ.set_total_duration(self.duration);
            GX.set_onset_and_duration(self.onset, self.duration);
            GY.set_onset_and_duration(self.onset, self.duration);
            GZ.set_onset_and_duration(self.onset, self.duration);
            GX.n_lines = self.diff.n_diff_ogse;
            GY.n_lines = self.diff.n_diff_ogse;
            GZ.n_lines = self.diff.n_diff_ogse;
            GX.shuffle_lines = true;
            GY.shuffle_lines = true;
            GZ.shuffle_lines = true;
        end % function

        %------------------------------------------------------------------
        % block functions : epi

        function generate_epi_block(self)

            % PhaseEncoding
            G_blockEPI_PEpre = self.add_gradient_phase_encoding('G_blockEPI_PEpre');
            G_blockEPI_PEpre.magnitude = -1;
            for i_pe = 1 : self.epi.n_pe
                obj = self.add_gradient_phase_encoding(sprintf('G_blockEPI_PE_%d', i_pe));
                obj.magnitude = 0.5;
            end

            % Readout
            G_blockEPI_ROpre = self.add_gradient_readout('G_blockEPI_ROpre');
            G_blockEPI_ROpre.magnitude = -1;
            polarity = -1;
            for i_pe = 1 : self.epi.n_pe
                obj = self.add_gradient_readout(sprintf('G_blockEPI_RO_%d', i_pe));
                polarity = polarity * -1;
                obj.magnitude = polarity;
            end

            % prepare magnitude of Echos
            if mod(self.epi.n_pe,2) == 0 % even
                magnitude_L = 1 :  self.epi.n_pe/2;
                magnitude = [magnitude_L fliplr(magnitude_L)] / max(magnitude_L);
            else % odd
                magnitude_L = 1 : (self.epi.n_pe-1)/2;
                magnitude = [magnitude_L magnitude_L(end)+1 fliplr(magnitude_L)] / (magnitude_L(end)+1);
            end

            % ADC & Echos
            for i_pe = 1 : self.epi.n_pe
                self.add_adc (sprintf('G_blockEPI_ADC_%d', i_pe));
                obj = self.add_echo(sprintf('G_blockEPI_Echo_%d', i_pe));
                obj.magnitude = magnitude(i_pe);
                if isfield(self.color, 'echo')
                    obj.color = self.color.echo;
                end
            end

        end % end

        function update_epi_elements(self)
            duration_RO = self.duration / self.epi.n_pe;

            for i_pe = 1 : self.epi.n_pe
                RO_i = self.get_elem(sprintf('G_blockEPI_RO_%d', i_pe));
                RO_i.set_total_duration(duration_RO);
                RO_i.set_onset_and_duration(self.onset + (i_pe-1) * duration_RO, duration_RO);

                ADC_i = self.get_elem(sprintf('G_blockEPI_ADC_%d', i_pe));
                ADC_i.duration = RO_i.dur_flattop;
                ADC_i.set_onset_at_grad_flattop(RO_i);

                Echo = self.get_elem(sprintf('G_blockEPI_Echo_%d', i_pe));
                Echo.set_using_ADC(ADC_i);

                PE_i = self.get_elem(sprintf('G_blockEPI_PE_%d', i_pe));
                PE_i.set_total_duration(RO_i.dur_ramp_up);
                PE_i.set_onset_at_elem_onset(RO_i);
                PE_i.color = 'black';
                PE_i.n_lines = 1;
            end

            RO_pre = self.get_elem('G_blockEPI_ROpre');
            RO_pre.set_moment(RO_i.get_total_moment()/2);
            RO_pre.set_offset_at_elem_onset(self.get_elem('G_blockEPI_RO_1'));

            PE_pre = self.get_elem('G_blockEPI_PEpre');
            PE_pre.set_moment((PE_i.get_total_moment() * self.epi.n_pe)/2);
            PE_pre.set_offset_at_elem_onset(self.get_elem('G_blockEPI_PE_1'));
            PE_pre.color = 'black';
            PE_pre.n_lines = 1;

        end % function

        %------------------------------------------------------------------
        % block functions : rf_pulse

        function generate_rf_pulse_block(self)
            for i_pulse = 1 : self.rf_pulse.n_pulse
                obj = self.add_rf_pulse(sprintf('RF_block_pulse_%d', i_pulse));
                obj.type = 'gaussian';
                obj.color = 'blue';
            end
            for i_dot = 1 : self.rf_pulse.n_dot
                obj = self.add_rf_pulse(sprintf('RF_block_dot_%d', i_dot));
                obj.type = '.';
                obj.color = 'black';
                obj.n_points = 1;
                obj.magnitude = 0.5;
            end
        end % end

        function update_rf_pulse_elements(self)
            if self.rf_pulse.n_dot > 0
                pulse_duration = self.duration /  (self.rf_pulse.n_pulse+1);
            else
                pulse_duration = self.duration /   self.rf_pulse.n_pulse;
            end
            onset = self.onset;
            for i_pulse = 1 : self.rf_pulse.n_pulse
                if self.rf_pulse.n_dot > 0 && i_pulse == self.rf_pulse.n_pulse
                    onset = onset + pulse_duration/(self.rf_pulse.n_dot+1);
                    for i_dot = 1 : self.rf_pulse.n_dot
                        Dot_i = self.get_elem(sprintf('RF_block_dot_%d', i_dot));
                        Dot_i.set_onset_and_duration(onset, 0);
                        onset = onset + pulse_duration/(self.rf_pulse.n_dot+1);
                    end
                end
                RF_i = self.get_elem(sprintf('RF_block_pulse_%d', i_pulse));
                RF_i.set_onset_and_duration(onset, pulse_duration);
                onset = onset + pulse_duration;
            end

        end % function

        %------------------------------------------------------------------
        % commun methods

        function obj = add_gradient_slice_selection(self, name)
            obj      = self.add_element('mrisd.gradient', name);
            obj.type = mrisd.grad_type.slice_selection;
        end % function
        function obj = add_gradient_phase_encoding(self, name)
            obj      = self.add_element('mrisd.gradient', name);
            obj.type = mrisd.grad_type.phase_encoding;
        end % function
        function obj = add_gradient_readout(self, name)
            obj      = self.add_element('mrisd.gradient', name);
            obj.type = mrisd.grad_type.readout;
        end % function
        function obj = add_adc(self, name)
            obj      = self.add_element('mrisd.adc', name);
        end % function
        function obj = add_echo(self, name)
            obj      = self.add_element('mrisd.echo', name);
        end % function
        function obj = add_rf_pulse(self, name)
            obj      = self.add_element('mrisd.rf_pulse', name);
        end % function

        function obj = add_element(self, type, name)
            obj         = feval(type);
            obj.name    = name;
            obj.diagram = self.diagram;
            self.element_array{end+1} = obj;
            self.diagram.store_element(obj);
        end % function

        function obj = get_elem(self, name)
            names = cellfun(@(x) x.name, self.element_array, 'UniformOutput', 0)';
            idx = strcmp(names, name);
            obj = self.element_array{idx};
        end

    end % methods

end % classdef
