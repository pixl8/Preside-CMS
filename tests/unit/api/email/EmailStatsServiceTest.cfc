component extends="resources.HelperObjects.PresideBddTestCase" {

	function run() {
		describe( "regenerateSummaryData()", function(){
			it( "should rebuild bot open and bot click counters from activity rows", function(){
				var service    = _getService();
				var templateId = CreateUUId();
				var seen       = [];

				mockActivityDao.$( "selectData" ).$callback( function(){
					if ( arguments.getSqlAndParamsOnly ?: false ) {
						return { sql="select 1", params=[] };
					}

					if ( IsStruct( arguments.filter ?: "" ) && StructKeyExists( arguments.filter, "activity_type" ) ) {
						seen.append( arguments.filter.activity_type );
					}

					return QueryNew( "n,hour_start,link,link_body,link_title" );
				} );

				service.regenerateSummaryData( templateId=templateId );

				expect( seen ).toInclude( "bot_open" );
				expect( seen ).toInclude( "bot_click" );
				expect( mockLoggingService.$callLog().recomputeOpenAndClickCounts.len() ).toBe( 1 );
				expect( mockLoggingService.$callLog().recomputeOpenAndClickCounts[ 1 ].templateId ).toBe( templateId );
			} );
		} );

		describe( "getSummaryStats()", function(){
			it( "should return a zero click to open rate, without error, when there are clicks but no opens", function(){
				var service = _getService();

				mockStatsDao.$( "selectData", _summaryCounts( sendCount=1, uniqueOpenCount=0, uniqueClickCount=1 ) );

				var stats = service.getSummaryStats( templateId=CreateUUId() );

				expect( stats.clickToOpenRate ).toBe( 0 );
				expect( stats.clickThroughRate ).toBe( 100 );
				expect( stats.openRate ).toBe( 0 );
			} );

			it( "should return a zero click to open rate when there are no opens and no clicks", function(){
				var service = _getService();

				mockStatsDao.$( "selectData", _summaryCounts( sendCount=10, uniqueOpenCount=0, uniqueClickCount=0 ) );

				expect( service.getSummaryStats( templateId=CreateUUId() ).clickToOpenRate ).toBe( 0 );
			} );

			it( "should return a zero click to open rate when there are opens but no clicks", function(){
				var service = _getService();

				mockStatsDao.$( "selectData", _summaryCounts( sendCount=10, uniqueOpenCount=4, uniqueClickCount=0 ) );

				expect( service.getSummaryStats( templateId=CreateUUId() ).clickToOpenRate ).toBe( 0 );
			} );

			it( "should calculate the click to open rate as unique clicks as a percentage of unique opens", function(){
				var service = _getService();

				mockStatsDao.$( "selectData", _summaryCounts( sendCount=20, uniqueOpenCount=8, uniqueClickCount=2 ) );

				var stats = service.getSummaryStats( templateId=CreateUUId() );

				expect( stats.clickToOpenRate ).toBe( 25 );
				expect( stats.openRate ).toBe( 40 );
				expect( stats.clickThroughRate ).toBe( 10 );
			} );
		} );
	}

	private query function _summaryCounts(
		  numeric sendCount        = 0
		, numeric uniqueOpenCount  = 0
		, numeric uniqueClickCount = 0
	) {
		var counts = QueryNew( "send_count_filtered,send_count,delivery_count,fail_count,unique_open_count,open_count,unique_click_count,click_count,unsubscribe_count,spam_count,bot_open_count,bot_click_count" );

		QueryAddRow( counts, {
			  send_count_filtered = arguments.sendCount
			, send_count          = arguments.sendCount
			, delivery_count      = arguments.sendCount
			, fail_count          = 0
			, unique_open_count   = arguments.uniqueOpenCount
			, open_count          = arguments.uniqueOpenCount
			, unique_click_count  = arguments.uniqueClickCount
			, click_count         = arguments.uniqueClickCount
			, unsubscribe_count   = 0
			, spam_count          = 0
			, bot_open_count      = 0
			, bot_click_count     = 0
		} );

		return counts;
	}

	private any function _getService() {
		var service = createMock( object=new preside.system.services.email.EmailStatsService() );
		var wirebox = CreateStub();
		var coldbox = CreateStub();

		mockActivityDao    = CreateStub();
		mockTemplateDao    = CreateStub();
		mockStatsDao       = CreateStub();
		mockSqlRunner      = CreateStub();
		mockLoggingService = CreateStub();

		service.$property( propertyName="activityDao"    , mock=mockActivityDao );
		service.$property( propertyName="templateDao"    , mock=mockTemplateDao );
		service.$property( propertyName="statsSummaryDao", mock=mockStatsDao );
		service.$property( propertyName="sqlRunner"      , mock=mockSqlRunner );

		mockStatsDao.$( "deleteData" );
		mockTemplateDao.$( "updateData" );
		mockActivityDao.$( "getDsn", "dummy" );
		mockSqlRunner.$( "runSql", QueryNew( "n,hour_start" ) );
		mockLoggingService.$( "recomputeOpenAndClickCounts" );

		coldbox.$( "getWirebox", wirebox );
		wirebox.$( "getInstance" ).$args( "emailLoggingService" ).$results( mockLoggingService );
		service.$( "$getColdbox", coldbox );
		service.$( "$systemOutput" );

		return service;
	}

}
