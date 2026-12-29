component extends=testbox.system.BaseSpec {

    function beforeAll() {
        stripe = new stripe( 'fake_key', { resources: [ 'customers', 'charges', 'accounts', 'paymentIntents' ] } );
        httpService = getProperty( stripe, 'httpService' );
        prepareMock( httpService );
        httpService.$( 'exec', {
            responseHeader: { 'Content-Type': 'application/json', 'Request-Id': '' },
            statuscode: '200 OK',
            filecontent: '{}'
        } );
    }

    function run() {
        describe( 'An API call', function() {
            afterEach( function() {
                httpService.$reset();
            } );

            it( 'supports positional arguments', function() {
                var res = stripe.charges.create( { customer: 'customer_id', amount: 2000, currency: 'usd' } );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.body ).toBe( 'amount=2000&currency=usd&customer=customer_id' );
            } );

            it( 'supports named arguments', function() {
                var res = stripe.charges.create( customer = 'customer_id', amount = 2000, currency = 'usd' );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.body ).toBe( 'amount=2000&currency=usd&customer=customer_id' );
            } );

            it( 'supports positional arguments used in the URL', function() {
                var res = stripe.charges.retrieve( 'charge_id' );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe( 'https://api.stripe.com/v1/charges/charge_id' );
            } );

            it( 'supports named arguments used in the URL', function() {
                var res = stripe.charges.retrieve( charge_id = 'charge_id' );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe( 'https://api.stripe.com/v1/charges/charge_id' );
            } );

            it( 'supports named arguments used in the URL and body', function() {
                var res = stripe.customers.updateSource(
                    customer_id = 'customer_id',
                    source_id = 'source_id',
                    metadata = { 'a': 1 }
                );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe(
                    'https://api.stripe.com/v1/customers/customer_id/sources/source_id'
                );
                expect( httpRequest.body ).toBe( 'metadata%5Ba%5D=1' );
            } );

            it( 'supports positional arguments used in the URL and body', function() {
                var res = stripe.customers.updateSource( 'customer_id', 'source_id', { metadata: { 'a': 1 } } );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe(
                    'https://api.stripe.com/v1/customers/customer_id/sources/source_id'
                );
                expect( httpRequest.body ).toBe( 'metadata%5Ba%5D=1' );
            } );

            it( 'throws an error on a missing positional argument used in the URL', function() {
                var exceptionRegex =
                    '`customers.updateSource\(\)` missing positional argument `source_id` at index \[2\]';
                expect( function() {
                    stripe.customers.updateSource( 'customer_id' );
                } ).toThrow( 'StripeValidationException', exceptionRegex );
            } );

            it( 'throws an error when a positional argument used in the URL is not a simple value', function() {
                var exceptionRegex =
                    '`customers.updateSource\(\)` positional argument `source_id` at index \[2\] is not a simple value';
                expect( function() {
                    stripe.customers.updateSource( 'customer_id', { } );
                } ).toThrow( 'StripeValidationException', exceptionRegex );
            } );

            it( 'throws an error on a missing named argument used in the URL', function() {
                var exceptionRegex = '`customers.updateSource\(\)` missing required argument `source_id`';
                expect( function() {
                    stripe.customers.updateSource( customer_id = 'customer_id' );
                } ).toThrow( 'StripeValidationException', exceptionRegex );
            } );

            it( 'throws an error when a named argument used in the URL is not a simple value', function() {
                var exceptionRegex = '`customers.updateSource\(\)` argument `source_id` is not a simple value';
                expect( function() {
                    stripe.customers.updateSource( customer_id = 'customer_id', source_id = { } );
                } ).toThrow( 'StripeValidationException', exceptionRegex );
            } );

            it( 'supports truthy boolean arguments', function() {
                var res = stripe.paymentIntents.create( {
                    'amount': 1400,
                    'currency': 'usd',
                    'automatic_payment_methods': { 'enabled': javacast( 'boolean', 1 ) }
                } );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.body ).toBe(
                    'amount=1400&automatic_payment_methods%5Benabled%5D=true&currency=usd'
                );
            } );
        } );

        describe( 'An API call with convertToCents enabled', function() {
            it( 'converts car rental amounts but not the distance travelled', function() {
                var centsStripe = new stripe( 'fake_key', {
                    apiVersion: '2026-12-16.endive',
                    convertToCents: true,
                    resources: [ 'paymentIntents' ]
                } );
                var centsHttpService = getProperty( centsStripe, 'httpService' );
                prepareMock( centsHttpService );
                centsHttpService.$( 'exec', {
                    responseHeader: { 'Content-Type': 'application/json', 'Request-Id': '' },
                    statuscode: '200 OK',
                    filecontent: '{}'
                } );

                centsStripe.paymentIntents.update( 'pi_123', {
                    payment_details: { car_rental_data: [ { distance: { amount: 120 }, total: { amount: 50 } } ] }
                } );
                var body = urlDecode( centsHttpService.$callLog().exec[ 1 ][ 1 ].body );
                expect( listToArray( body, '&' ) ).toInclude(
                    'payment_details[car_rental_data][0][distance][amount]=120'
                );
                expect( listToArray( body, '&' ) ).toInclude(
                    'payment_details[car_rental_data][0][total][amount]=5000'
                );
            } );

            for ( var version in [ 'endive', 'dahlia', 'clover', 'basil', 'acacia', 'legacy' ] ) {
                it(
                    title = 'does not convert quantities or usage thresholds (#version#)',
                    data = { version: version },
                    body = function( data ) {
                        var quantityStripe = new stripe( 'fake_key', {
                            apiVersion: data.version == 'legacy' ? '2024-06-20' : '2026-01-01.#data.version#',
                            convertToCents: true,
                            resources: [ 'subscriptions', 'tax.calculations' ]
                        } );
                        expect( quantityStripe.getConfig().get( 'major_api_version' ) ).toBe( data.version );
                        var quantityHttpService = getProperty( quantityStripe, 'httpService' );
                        prepareMock( quantityHttpService );
                        quantityHttpService.$( 'exec', {
                            responseHeader: { 'Content-Type': 'application/json', 'Request-Id': '' },
                            statuscode: '200 OK',
                            filecontent: '{}'
                        } );

                        quantityStripe.tax.calculations.create( {
                            currency: 'usd',
                            line_items: [ { amount: 10, quantity: 4 } ]
                        } );
                        var body = listToArray( urlDecode( quantityHttpService.$callLog().exec[ 1 ][ 1 ].body ), '&' );
                        expect( body ).toInclude( 'line_items[0][quantity]=4' );
                        expect( body ).toInclude( 'line_items[0][amount]=1000' );

                        quantityStripe.subscriptions.update( 'sub_123', {
                            items: [ { billing_thresholds: { usage_gte: 10 } } ]
                        } );
                        body = listToArray( urlDecode( quantityHttpService.$callLog().exec[ 2 ][ 1 ].body ), '&' );
                        expect( body ).toInclude( 'items[0][billing_thresholds][usage_gte]=10' );
                    }
                );
            }
        } );

        describe( 'The stripe.accounts.retrieve() method', function() {
            afterEach( function() {
                httpService.$reset();
            } );

            it( 'supports being called with no arguments', function() {
                var res = stripe.accounts.retrieve();
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe( 'https://api.stripe.com/v1/account' );
            } );

            it( 'supports being called with a positional account_id', function() {
                var res = stripe.accounts.retrieve( 'account_id' );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe( 'https://api.stripe.com/v1/accounts/account_id' );
            } );

            it( 'supports being called with a named account_id', function() {
                var res = stripe.accounts.retrieve( account_id = 'account_id' );
                var httpRequest = httpService.$callLog().exec[ 1 ][ 1 ];
                expect( httpRequest.attrColl.url ).toBe( 'https://api.stripe.com/v1/accounts/account_id' );
            } );
        } );
    }

}
