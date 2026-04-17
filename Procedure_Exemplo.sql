CREATE OR REPLACE PROCEDURE openk_semaforo.SP_PROCESSA_CLIENTE (PEDIDO NUMBER, CLIENTE_ERP OUT VARCHAR)
IS
  vEXCEPTION EXCEPTION;
  P_CODPARCRET NUMBER;
  P_IDCLIENTE NUMBER;
  P_ESTADO VARCHAR(2);

BEGIN
-- VERIFICA SE O CLIENTE JA ESTA CADASTRADO = CODIGO ERP
    SELECT  A.CODIGO_REFERENCIA_ERP INTO P_CODPARCRET
      FROM openk_semaforo.CLIENTE A, 
	       openk_semaforo.pedido p
     where A.id      = p.cliente_id
       AND P.PEDIDO_OKING_ID = PEDIDO;

 IF P_CODPARCRET IS NULL THEN

BEGIN

	INSERT INTO NOVESETE.pcclientfv (IMPORTADO,TIPOOPERACAO,CGCENT,CLIENTE,FANTASIA,IEENT,ENDERENT,NUMEROENT,COMPLEMENTOENT,BAIRROENT,MUNICENT,ESTENT,TELENT,CEPENT,EMAILNFE,CODPRACA,CODCIDADEIBGE,endercom,numerocom,complementocom,bairrocom,telcom,municcom,estcom,cepcom,codatv1,CODUSUR1,codpais,CONTRIBUINTE,CONSUMIDORFINAL)
             SELECT DISTINCT
                 '1', -- IMPORTADO
                 'I', -- TIPOOPERACAO                 
				 
				 CASE WHEN A.TIPO_PESSOA ='F' 
				      THEN regexp_replace(LPAD(A.CPF_CNPJ, 11),'([0-9]{3})([0-9]{3})([0-9]{3})','\1.\2.\3-')
					  ELSE regexp_replace(LPAD(A.CPF_CNPJ, 14),'([0-9]{2})([0-9]{3})([0-9]{3})([0-9]{4})','\1.\2.\3/\4-')
				 END, -- CGCENT
				 
                 A.RAZAO_SOCIAL, -- CLIENTE
                 A.NOME, -- FANTASIA
                 CASE WHEN A.INSCRICAO_ESTADUAL IS NULL THEN 'ISENTO'
                      ELSE A.INSCRICAO_ESTADUAL
                 END, -- IEENT
				 
				 -- Endereco de Entrega
                 CASE WHEN p.END_ENTREGA_LOGRADOURO IS NULL THEN '' ELSE SUBSTR(p.END_ENTREGA_LOGRADOURO, 0, 40) END, -- ENDERENT
                 p.END_ENTREGA_NUMERO, -- NUMEROENT
                 p.END_ENTREGA_COMPLEMENTO, -- COMPLEMENTOENT
                 p.END_ENTREGA_BAIRRO, -- BAIRROENT
                 CASE WHEN p.END_ENTREGA_CIDADE IS NULL THEN '' ELSE SUBSTR(p.END_ENTREGA_CIDADE, 0, 15) END, -- MUNICENT
                 p.END_ENTREGA_ESTADO, -- ESTENT

                 REPLACE(TRANSLATE(NVL(A.TELEFONE_RESIDENCIAL,A.TELEFONE_CELULAR),'( ) - .',' '), ' ',''), -- TELENT
                 p.END_ENTREGA_CEP, -- CEPENT
                 A.EMAIL, -- EMAILNFE
                 CASE WHEN p.END_ENTREGA_ESTADO = 'RJ' THEN 4210
				      WHEN p.END_ENTREGA_ESTADO = 'ES' THEN 4208
				 END, -- CODPRACA
                 p.END_ENTREGA_CODIGO_IBGE, -- CODCIDADEIBGE
				 

                 --INICIO ADICIONADO CONFORME ORIENTAÇÃO TOTVS--
                 CASE WHEN A.END_PRINCIPAL_LOGRADOURO IS NULL THEN '' ELSE SUBSTR(A.END_PRINCIPAL_LOGRADOURO, 0, 40) END, -- endercom
                 A.END_PRINCIPAL_NUMERO, -- numerocom
                 A.END_PRINCIPAL_COMPLEMENTO, -- complementocom
                 A.END_PRINCIPAL_BAIRRO, -- bairrocom
                 REPLACE(TRANSLATE(NVL(A.TELEFONE_RESIDENCIAL,A.TELEFONE_CELULAR),'( ) - .',' '), ' ',''), -- telcom
                 CASE WHEN A.END_PRINCIPAL_CIDADE IS NULL THEN '' ELSE SUBSTR(A.END_PRINCIPAL_CIDADE, 0, 15) END, -- municcom
                 A.END_PRINCIPAL_ESTADO, -- estcom
                 A.END_PRINCIPAL_CEP, -- cepcom
                 --FIM CONFORME ORIENTAÇÃO TOTVS--
                 15, -- codatv1
                 13, -- CODUSUR1
                 1058, -- codpais
                 CASE WHEN A.INSCRICAO_ESTADUAL IS NOT NULL THEN 'S'
                      WHEN A.INSCRICAO_ESTADUAL IS NULL OR A.INSCRICAO_ESTADUAL = 'ISENTO' THEN 'N'
                 END, -- CONTRIBUINTE
                 CASE WHEN A.INSCRICAO_ESTADUAL IS NULL THEN 'S'
                      WHEN A.INSCRICAO_ESTADUAL IS NOT NULL THEN 'N'
                 END -- CONSUMIDORFINAL

          FROM openk_semaforo.CLIENTE A,
               openk_semaforo.pedido p
         where A.id      = p.cliente_id
        AND P.PEDIDO_OKING_ID = PEDIDO;
   commit;

begin
    -- Chama procedure de Importar Cliente
    
    NOVESETE.importarcadastros.importar;
   commit;

BEGIN
    -- Seleciona o Codigo do ERP
        SELECT DISTINCT B.CODCLI    , CLI.ID     , p.END_ENTREGA_ESTADO
                   into P_CODPARCRET, P_IDCLIENTE, P_ESTADO
          FROM       NOVESETE.PCCLIENT B, 
               openk_semaforo.CLIENTE  cli, 
               openk_semaforo.pedido   p
         WHERE (CASE WHEN cli.TIPO_PESSOA ='F' 
                     THEN regexp_replace(LPAD(cli.CPF_CNPJ, 11),'([0-9]{3})([0-9]{3})([0-9]{3})','\1.\2.\3-')
                     ELSE regexp_replace(LPAD(cli.CPF_CNPJ, 14),'([0-9]{2})([0-9]{3})([0-9]{3})([0-9]{4})','\1.\2.\3/\4-')
                 END)            = B.CGCENT
           AND cli.id            = p.cliente_id
           AND P.PEDIDO_OKING_ID = PEDIDO;

    --ATUALIZA CODIGO ERP NO SEMAFORO

    UPDATE openk_semaforo.CLIENTE
       SET CODIGO_REFERENCIA_ERP = P_CODPARCRET
     WHERE ID = P_CODPARCRET
       AND CODIGO_REFERENCIA_ERP IS NULL;

	--INFORMAÇÕES A SEREM INSERIDAS NA TABELA DE PREÇO DO CLIENTE
	-- SE UF='RJ'
	IF (P_ESTADO = 'RJ'	) THEN
		INSERT INTO NOVESETE.PCTABPRCLI (NUMREGIAO, DTULTALTER, CODFUNCULTALTER, CODFILIALNF, CODCLI)
		SELECT 22 -- NUMREGIAO
			 , TRUNC(SYSDATE) -- DTULTALTER
			 , 13 -- CODFUNCULTALTER
			 , '3' -- CODFILIALNF
			 , P_CODPARCRET -- CODCLI
		FROM CLIENTE cli
	   WHERE cli.id = P_IDCLIENTE
	    AND NOT EXISTS(SELECT 1
					     FROM NOVESETE.PCTABPRCLI
					    WHERE NUMREGIAO = 22
					      AND CODCLI = P_CODPARCRET
					      AND CODFILIALNF = '3');
	END IF;
	
	-- SE UF='ES'
	IF (P_ESTADO = 'ES'	) THEN
		INSERT INTO NOVESETE.PCTABPRCLI (NUMREGIAO, DTULTALTER, CODFUNCULTALTER, CODFILIALNF, CODCLI)
		SELECT 21 -- NUMREGIAO
			 , TRUNC(SYSDATE) -- DTULTALTER
			 , 13 -- CODFUNCULTALTER
			 , '3' -- CODFILIALNF
			 , P_CODPARCRET -- CODCLI
		FROM CLIENTE cli
	   WHERE cli.id = P_IDCLIENTE
	   AND NOT EXISTS(SELECT 1
					    FROM NOVESETE.PCTABPRCLI
					   WHERE NUMREGIAO = 21
  					     AND CODCLI = P_CODPARCRET
					     AND CODFILIALNF = '3');
	END IF;	
	
	-- Tabela Usuário Cliente [PERSONALIZADO]				   
	INSERT INTO NOVESETE.pcusurcli (CODUSUR, CODCLI, TIPOOPER, ENVIAFV) 
	SELECT  1108 -- CODUSUR
	      , P_CODPARCRET -- CODCLI
		  , 'E' -- TIPOOPER
		  , 'S' -- ENVIAFV
	  FROM DUAL
	 WHERE  NOT EXISTS(SELECT 1
					     FROM NOVESETE.pcusurcli
					    WHERE CODUSUR  = 1108
					      AND CODCLI   = P_CODPARCRET
					      AND TIPOOPER = 'E'
					      AND ENVIAFV  = 'S');
					   
    -- RETORNO O NOVO [CLIENTE_ERP] na tabela semaforo
        CLIENTE_ERP := P_CODPARCRET;

    COMMIT;

END;

END;

END;

ELSE

	--CLIENTE JA POSSUI CODIGO ERP
    -- RETORNO O NOVO [CLIENTE_ERP] na tabela semaforo
        CLIENTE_ERP := P_CODPARCRET;

END IF;

END SP_PROCESSA_CLIENTE;