( function( $ ){
	var $progressContainer = $( "#ad-hoc-task-progress-container" )
	  , statusUpdateUrl    = cfrequest.adhocTaskStatusUpdateUrl || "";

	if ( !$progressContainer.length || !statusUpdateUrl.length ) {
		return;
	}

	var $timeArea    = $( '#task-log-timetaken' )
	  , $statusLabel = $( '#task-status-label' )
	  , $progressBar = $progressContainer.find( ".progress:first" )
	  , $cancelBtn   = $( '#task-cancel-button' )
	  , $resultBtn   = $( '#view-result-button' )
	  , $logArea     = $( '#taskmanager-log' )
	  , hasLogArea   = $logArea.length
	  , logArea      = hasLogArea ? $logArea.get(0) : null
	  , lineCount    = cfrequest.adhocTaskLineCount || ""
	  , fetchRate    = 1000
	  , fetchUpdate, processUpdate, intervalId, scrollToBottom, setProgress;

	scrollToBottom = function(){
		if ( hasLogArea ) {
			$logArea.animate( {scrollTop: logArea.scrollHeight - logArea.clientHeight}, 400 );
		}
	};

	fetchUpdate = function(){
		$.get( statusUpdateUrl, { fetchAfterLines : lineCount }, processUpdate );
	};

	setProgress = function( progress ){
		$progressBar.attr( "data-percent", progress + "%" );
		$progressBar.find( ".progress-bar:first" ).css( "width", progress + "%" );
	};

	processUpdate = function( data ) {
		var isRunning           = data.status == "running"
		  , isFinished          = $.inArray( data.status, [ "succeeded", "failed", "cancelled", "discarded" ] ) !== -1
		  , wasScrolledToBottom = hasLogArea ? ( logArea.scrollHeight - logArea.clientHeight <= logArea.scrollTop + 1 ) : false;

		$timeArea.html( data.timeTaken );
		$statusLabel.html( data.statusLabel );

		if ( $.trim( data.log ).length ) {
			$logArea.html( $logArea.html() + String.fromCharCode( 10 ) + data.log );
			lineCount = data.logLineCount;

			if ( wasScrolledToBottom ) {
				scrollToBottom();
			}
		}

		if ( data.status != "discarded" ) {
			setProgress( data.progress );
		}

		if ( isFinished ) {
			clearInterval( intervalId );
			$timeArea.parent().removeClass( "running blue orange" );

			if ( data.status == "discarded" ) {
				$timeArea.parent().removeClass( "red green" ).addClass( "grey" );
				$timeArea.siblings( ".time-taken, .running-for" ).hide();
			} else if ( data.status == "succeeded" ) {
				$timeArea.parent().addClass( "complete green" );
			} else {
				$timeArea.parent().addClass( "complete red" );
			}

			if ( data.status == "succeeded" && data.resultUrl.length ) {
				window.location = data.resultUrl;
			}

			if ( $cancelBtn.length ) {
				$cancelBtn.prop( "disabled", true );
				$cancelBtn.addClass( "btn-disabled disabled" );
			}

			$progressBar.removeClass( "active" );
			$progressBar.removeClass( "progress-striped" );
		} else if ( isRunning ) {
			$timeArea.parent().addClass( "running blue" ).removeClass( "orange red green" );
			$progressBar.addClass( "progress-striped active" );
		} else {
			$timeArea.parent().addClass( "orange" ).removeClass( "running blue red green" );
			$progressBar.removeClass( "progress-striped active" );
		}
	};

	intervalId = setInterval( fetchUpdate, fetchRate );
	if ( hasLogArea ) {
		setTimeout( scrollToBottom, 2000 );
	}

} )( presideJQuery );