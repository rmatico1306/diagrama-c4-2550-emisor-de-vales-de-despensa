workspace "Plataforma de Vales de Despensa PROFINSA" "Arquitectura C4 objetivo para producción en AWS. El MVP actual es un monolito modular Django/DRF con Next.js. La selección del procesador está por definir. Su integración, el patrocinador BIN y los demás terceros requieren confirmación contractual." {
	
	model {
		empresaCliente = person "Empresa cliente" {
			description "Empresa que contrata el servicio, administra sus usuarios y beneficiarios, solicita tarjetas, genera y envía pedidos de dispersión, paga por transferencia y consulta CFDI."
			tags "Cliente"
		}
		
		beneficiario = person "Beneficiario" {
			description "Colaborador que recibe, activa y utiliza el monedero electrónico de vales de despensa."
			tags "Beneficiario"
		}
		
		jefeAdministrativo = person "Jefe Administrativo PROFINSA" {
			description "Supervisa la dispersión y autoriza su envío al procesador. Solicita cambios de acceso del personal operativo."
			tags "Profinsa"
		}
		
		auxiliarVales = person "Auxiliar de Vales PROFINSA" {
			description "Opera con el perfil Operador del Monedero Electrónico. Da seguimiento a tarjetas, pedidos y comprobantes de pago. Solicita a Contabilidad/Tesorería la validación del pago."
			tags "Profinsa"
		}
		
		contabilidad = person "Contabilidad PROFINSA" {
			description "Verifica depósitos en banca electrónica y gestiona CFDI, notas de crédito y complementos."
			tags "Profinsa"
		}
		
		atencionProfinsa = person "Atención PROFINSA" {
			description "Atiende solicitudes, bloqueos, aclaraciones e incidentes de clientes y beneficiarios."
			tags "Profinsa"
		}
		
		tiSeguridad = person "TI y Seguridad PROFINSA" {
			description "Configura cuentas y permisos del personal operativo conforme al perfil autorizado."
			tags "Profinsa"
		}
		
		plataformaProfinsa = softwareSystem "Plataforma de Monedero Electrónico PROFINSA" {
			description "Gestiona pedidos, pagos, CFDI, dispersiones y tarjetas. PROFINSA revisa y autoriza o rechaza el pedido. La plataforma genera la proforma solo para pedidos autorizados. Registra movimientos para consulta y conciliación. El saldo oficial reside en el Core/Procesador."
			
			portalEmpresarial = container "Portal empresarial" {
				description "Permite a las empresas administrar usuarios, beneficiarios, tarjetas y pedidos, así como consultar pagos, facturas y reportes. Durante la transición comparte la misma aplicación Next.js con el portal operativo y separa las funciones mediante RBAC."
				technology "Next.js/React/TypeScript sobre Amazon CloudFront"
				tags "Web"
			}
			
			appBeneficiario = container "Aplicación del beneficiario" {
				description "Permite activar/bloquear la tarjeta, consultar saldo y movimientos y recibir notificaciones; las operaciones de tarjeta se orquestan mediante el backend PROFINSA hacia Nueve09."
				technology "Aplicación móvil"
				tags "Mobile,Planned"
			}
			
			portalOperacion = container "Portal operativo PROFINSA" {
				description "Separa por perfil las altas de clientes, la validación de tarjetahabientes, el seguimiento de tarjetas y pagos, la revisión de pedidos y la autorización final de dispersión. Incluye conciliación y soporte. El perfil que captura el resultado de la verificación bancaria está por confirmar."
				technology "Next.js/React/TypeScript sobre Amazon CloudFront"
				tags "Web"
			}
			
			capaEntrada = container "Capa de entrada y protección" {
				description "Publica el portal y las APIs, termina TLS, filtra tráfico malicioso, aplica límites y distribuye solicitudes."
				technology "Amazon Route 53 + CloudFront + AWS WAF + ALB/API Gateway"
				tags "API,Security"
			}
			
			identidadAccesos = container "Identidad y control de acceso" {
				description "Gestiona usuarios, MFA, sesiones, recuperación de acceso, roles y segregación de funciones. El MVP usa autenticación y sesiones de Django; Cognito e IAM Identity Center son el objetivo sujeto a una ADR de migración de identidad."
				technology "MVP: Django Auth; objetivo: Amazon Cognito + IAM Identity Center"
				tags "Security"
			}
			
			coreNegocio = container "API y core de negocio" {
				description "Orquesta clientes, usuarios, beneficiarios, pedidos, autorizaciones, reglas comerciales y estados del proceso. PROFINSA gobierna los datos operativos. El procesador mantiene el saldo oficial."
				technology "Python + Django + Django REST Framework en Amazon ECS Fargate"
				tags "Core"
				
				clientesComponent = component "Gestión de clientes" "Permite al Auxiliar dar de alta al cliente. Administra expediente, datos fiscales, condiciones comerciales y estatus." "Módulo backend"
				usuariosComponent = component "Usuarios y perfiles" "Aplica RBAC y MFA. Separa el envío del pedido por la empresa, su aprobación por el Auxiliar con el perfil Operador del Monedero Electrónico y la autorización final del Jefe Administrativo. TI configura cuentas y permisos según el perfil autorizado." "Módulo backend"
				beneficiariosComponent = component "Beneficiarios y layouts" "Valida altas individuales y masivas, permite al Auxiliar revisar y validar los registros de tarjetahabientes y conserva el mapeo con external_id/cardholder_id de Nueve09." "Módulo backend"
				pedidosComponent = component "Pedidos y autorizaciones" "Recibe pedidos de la empresa y registra la autorización o rechazo del Auxiliar de Vales. Genera la proforma del pedido autorizado." "Módulo backend"
				// Validar si la supervisión de la dispersión descrita en PS-00-P-00 incluye la autorización final previa al envío que exige el flujo vigente.
				workflowComponent = component "Motor de estados y reglas" "Exige un pedido aprobado por el Auxiliar, un pago en firme verificado por Contabilidad y la autorización final del Jefe Administrativo antes de enviar la dispersión al procesador." "Servicio de dominio"
				auditoriaComponent = component "Auditoría funcional" "Genera eventos de trazabilidad con usuario, fecha, origen, acción y resultado." "Servicio transversal"
			}
			
			pagos = container "Servicio de pagos" {
				description "Gestiona comprobantes, referencias y el estado del pago. Contabilidad verifica el depósito en banca electrónica. El perfil autorizado para capturar el resultado en el portal está por confirmar."
				technology "Módulo Django y tareas Celery; extraíble a servicio en Amazon ECS Fargate"
				tags "Core"
			}
			
			facturacion = container "Servicio de facturación" {
				description "Construye CFDI, solicita timbrado al PAC, administra reintentos, cancelaciones, sustituciones, complementos y disponibilidad de PDF/XML."
				technology "Servicio backend y worker en Amazon ECS Fargate"
				tags "Core,Tax,Planned"
			}
			
			dispersiones = container "Servicio de dispersiones" {
				description "Envía la instrucción idempotente al procesador tras verificar el pedido aprobado, el pago en firme y la autorización final del Jefe Administrativo. Registra el resultado."
				technology "Módulo Django y worker Celery; extraíble a servicio en Amazon ECS Fargate"
				tags "Core"
			}
			
			tarjetas = container "Servicio de tarjetas" {
				description "Mantiene el estado de negocio de tarjetas y orquesta alta de titular, asignación de tarjeta, activación, bloqueo/desbloqueo, reposición, saldo y movimientos mediante Nueve09."
				technology "Módulo Django; extraíble a servicio en Amazon ECS Fargate"
				tags "Core"
			}
			
			conciliacion = container "Motor de conciliación" {
				description "Compara pedidos, pagos, CFDI, dispersiones, transacciones y saldos de control contra la información obtenida de Nueve09."
				technology "Worker programado en Amazon ECS Fargate"
				tags "Core,Planned"
			}
			
			aclaraciones = container "Servicio de soporte y aclaraciones" {
				description "Gestiona casos, compras no reconocidas, cargos duplicados, devoluciones, reversos y evidencias; integra solicitudes al procesador cuando corresponda."
				technology "Servicio backend en Amazon ECS Fargate"
				tags "Core,Planned"
			}
			
			reportes = container "Servicio de reportes y evidencias" {
				description "Genera reportes operativos, fiscales, transaccionales y evidencias para auditoría y SAT."
				technology "Worker/reporting en Amazon ECS Fargate"
				tags "Reporting,Planned"
			}
			
			adaptadorNueve09 = container "Adaptador del procesador (Nueve09, candidato)" {
				description "Capa anticorrupción que aísla las APIs de Nueve09. Traduce IDs y estados; gestiona autenticación, cifrado, idempotencia, reintentos, timeouts, circuit breaker, consulta de cardholders/tarjetas/saldos/movimientos y recepción de eventos si el proveedor habilita webhooks."
				technology "Servicio de integración HTTPS/REST + SQS"
				tags "Integration,Nueve09,Planned"
			}
			
			adaptadorTarjetas = container "Adaptador del fabricante de tarjetas" {
				description "Envía órdenes de fabricación, personalización y entrega cuando este servicio no forme parte del alcance contratado con Nueve09."
				technology "Servicio de integración API/SFTP"
				tags "Integration,Planned"
			}
			
			notificaciones = container "Servicio de notificaciones" {
				description "Prepara códigos, enlaces de recuperación y avisos para su envío mediante el proveedor de correo o SMS. Gestiona también avisos push."
				technology "Integración con proveedor de mensajería por definir"
				tags "Integration,Planned"
			}
			
			colasEventos = container "Colas y eventos" {
				description "Desacopla timbrado, dispersiones/fondeos, layouts, notificaciones, reportes, conciliación y reintentos de integraciones."
				technology "Amazon SQS + Amazon EventBridge"
				tags "Messaging"
			}
			
			cache = container "Caché y control temporal" {
				description "Mantiene sesiones técnicas, rate limits, bloqueos e información temporal no maestra."
				technology "Amazon ElastiCache for Redis"
				tags "Database"
			}
			
			baseOperativa = container "Base de datos operativa" {
				description "Almacena clientes, usuarios, beneficiarios, pedidos, pagos, facturas, tarjetas, configuraciones y mapeos internos contra IDs de Nueve09; no almacena PAN completo."
				technology "Amazon RDS PostgreSQL Multi-AZ"
				tags "Database"
			}
			
			registroMovimientos = container "Registro de movimientos" {
				description "Mantiene movimientos internos de abono, compra, reverso, devolución y ajuste para control y conciliación; el saldo operativo/autorizador permanece en el procesador."
				technology "PostgreSQL"
				tags "Database,Movimientos,Planned"
			}
			
			repositorioDocumental = container "Repositorio documental" {
				description "Almacena expedientes, contratos, layouts, comprobantes, XML, PDF y evidencias del proveedor y del SAT."
				technology "Amazon S3 con KMS, versionado y retención"
				tags "Storage"
			}
			
			auditoriaLogs = container "Auditoría, monitoreo y seguridad" {
				description "Centraliza logs de aplicación, accesos e integraciones, genera alarmas y conserva evidencia protegida."
				technology "CloudWatch + CloudTrail + AWS Config + GuardDuty + Security Hub + S3 Object Lock"
				tags "Security,Database"
			}
			
			secretosLlaves = container "Secretos y llaves criptográficas" {
				description "Protege API keys/tokens y llaves de integración con Nueve09, PAC y otros terceros."
				technology "AWS Secrets Manager + AWS KMS"
				tags "Security"
			}
		}
		
		nueve09 = softwareSystem "Core/Procesador (por definir)" {
			description "Administra tarjetas, saldos, dispersión y transacciones. Alcance y SLA por confirmar."
			tags "External,Processor,PendingContract"
		}
		
		patrocinadorBin = softwareSystem "Esquema BIN (propio o patrocinado, por definir)" {
			description "El programa de tarjetas puede operar con BIN propio o patrocinado. La modalidad y las responsabilidades aplicables están por definir."
			tags "External,BIN,PendingContract"
		}
		
		comercioRed = softwareSystem "Comercio / red de pagos" {
			description "Recibe la tarjeta en el comercio y envía la compra a autorización. Red por confirmar."
			tags "External,Commerce"
		}
		
		proveedorAvisos = softwareSystem "Proveedor de correo o SMS (por definir)" "Envía códigos o enlaces de recuperación y avisos." "External,Supplier,PendingContract"
		
		pac = softwareSystem "Proveedor Autorizado de Certificación (PAC)" "Valida, timbra, certifica y procesa operaciones fiscales de CFDI. Proveedor y contrato pendientes de confirmar." "External,TaxProvider,PendingContract"
		banco = softwareSystem "Banco / información bancaria" "Recibe transferencias y permite verificar depósitos en banca electrónica. Integración con la plataforma por confirmar." "External,Bank,PendingContract"
		fabricanteTarjetas = softwareSystem "Fabricante y personalizador de tarjetas" "Fabrica y personaliza las tarjetas físicas. PROFINSA podrá contratar este servicio con un fabricante externo o a través del Core/Procesador. Modalidad por confirmar" "External,Supplier,PendingContract"
		sat = softwareSystem "SAT" "Autoridad que regula, autoriza y verifica el cumplimiento del emisor." "External,Authority"
		
		plataformaProfinsa -> proveedorAvisos "Solicita envío de correo o SMS"
		plataformaProfinsa -> nueve09 "Envía dispersiones autorizadas y solicita operaciones y consultas de tarjetas"
		nueve09 -> plataformaProfinsa "Entrega resultados y movimientos"
		identidadAccesos -> notificaciones "Solicita envío de códigos o enlaces de recuperación"
		colasEventos -> notificaciones "Entrega eventos para avisos operativos"
		notificaciones -> proveedorAvisos "Solicita entrega de correo o SMS"
		
		empresaCliente -> plataformaProfinsa "Administra usuarios y beneficiarios, genera y envía pedidos, consulta pagos, CFDI y reportes" "HTTPS"
		empresaCliente -> banco "Paga el pedido por transferencia"
		empresaCliente -> atencionProfinsa "Reporta incidencias" "Línea de atención"
		beneficiario -> plataformaProfinsa "Activa/administra su tarjeta y consulta saldo y movimientos" "App móvil / HTTPS"
		beneficiario -> atencionProfinsa "Reporta robo, extravío o aclaraciones" "Línea de atención"
		// La aprobación inicial del pedido corresponde al perfil Operador autorizado de PROFINSA.
		// Queda pendiente ratificar si ese perfil se asigna al Auxiliar de Vales.
		auxiliarVales -> plataformaProfinsa "Registra clientes, valida tarjetahabientes y da seguimiento a tarjetas y comprobantes de pago" "HTTPS / MFA"
		jefeAdministrativo -> plataformaProfinsa "Autoriza el envío de la dispersión al procesador" "HTTPS / MFA"
		// La confirmación bancaria se registra en la plataforma. El perfil que la captura está por definir.
		contabilidad -> plataformaProfinsa "Gestiona CFDI, notas de crédito y complementos" "HTTPS / MFA"
		atencionProfinsa -> plataformaProfinsa "Atiende solicitudes e incidentes" "HTTPS / MFA"
		tiSeguridad -> plataformaProfinsa "Configura cuentas y permisos y consulta bitácoras y evidencias" "HTTPS / MFA"
		tiSeguridad -> sat "Aporta evidencias técnicas para verificaciones" "Portal / Expediente"
		contabilidad -> banco "Verifica que el depósito esté en firme" "Banca electrónica"
		
		empresaCliente -> portalEmpresarial "Administra usuarios y beneficiarios, genera y envía pedidos y consulta documentos" "HTTPS"
		beneficiario -> appBeneficiario "Usa" "HTTPS"
		// Validar responsables y permisos para el seguimiento de excepciones operativas y la revisión y resolución de diferencias de conciliación.
		auxiliarVales -> portalOperacion "Operador del Monedero Electrónico. Da de alta clientes, valida tarjetahabientes, sigue tarjetas y pagos y aprueba o rechaza pedidos" "HTTPS / MFA"
		jefeAdministrativo -> portalOperacion "Autoriza el envío de la dispersión al procesador" "HTTPS / MFA"
		// Confirmar en el BBP y la matriz si Contabilidad puede registrar el resultado y por qué canal el Jefe solicita cambios de acceso operativo.
		contabilidad -> portalOperacion "Registra el pago en firme (por confirmar) y gestiona CFDI" "HTTPS/MFA"
		atencionProfinsa -> portalOperacion "Gestiona casos" "HTTPS/MFA"
		tiSeguridad -> portalOperacion "Configura cuentas y permisos y consulta bitácoras y evidencias" "HTTPS/MFA"
		
		portalEmpresarial -> capaEntrada "Consume portal y APIs" "HTTPS"
		appBeneficiario -> capaEntrada "Consume APIs" "HTTPS/JSON"
		portalOperacion -> capaEntrada "Consume portal y APIs" "HTTPS"
		capaEntrada -> identidadAccesos "Valida tokens, sesiones y permisos"
		capaEntrada -> coreNegocio "Enruta solicitudes de negocio"
		capaEntrada -> pagos "Enruta operaciones de pago"
		capaEntrada -> facturacion "Enruta consultas y operaciones fiscales"
		capaEntrada -> dispersiones "Enruta operaciones autorizadas"
		capaEntrada -> tarjetas "Enruta operaciones de tarjetas"
		capaEntrada -> aclaraciones "Enruta soporte y aclaraciones"
		capaEntrada -> reportes "Enruta consultas de reportes"
		capaEntrada -> auditoriaLogs "Registra solicitudes y eventos de seguridad"
		
		coreNegocio -> baseOperativa "Lee y escribe información maestra"
		coreNegocio -> repositorioDocumental "Gestiona expedientes y layouts"
		coreNegocio -> colasEventos "Publica eventos de negocio"
		coreNegocio -> auditoriaLogs "Registra trazabilidad"
		coreNegocio -> cache "Usa datos temporales y bloqueos"
		
		pagos -> baseOperativa "Gestiona estados y referencias de pago"
		pagos -> repositorioDocumental "Almacena comprobantes"
		pagos -> colasEventos "Publica pago validado o rechazado"
		
		facturacion -> baseOperativa "Consulta pedidos/pagos y registra datos fiscales"
		facturacion -> repositorioDocumental "Almacena XML, PDF y acuses"
		facturacion -> pac "Solicita operaciones fiscales y recibe resultados" "HTTPS/API/Webhook"
		facturacion -> secretosLlaves "Obtiene credenciales autorizadas"
		facturacion -> colasEventos "Procesa timbrado y reintentos"
		
		dispersiones -> baseOperativa "Verifica pedido aprobado, pago en firme y autorización final"
		dispersiones -> registroMovimientos "Registra instrucción y resultado de fondeo"
		dispersiones -> adaptadorNueve09 "Solicita fondeo/dispersión idempotente"
		dispersiones -> colasEventos "Publica resultados y reintentos"
		dispersiones -> auditoriaLogs "Registra operaciones críticas"
		
		tarjetas -> baseOperativa "Gestiona relación y estado interno de tarjetas"
		tarjetas -> adaptadorNueve09 "Alta titular, asigna, activa, bloquea, desbloquea, repone y consulta"
		tarjetas -> adaptadorTarjetas "Solicita fabricación/personalización si aplica"
		tarjetas -> colasEventos "Publica cambios de estado"
		tarjetas -> auditoriaLogs "Registra operaciones"
		
		adaptadorNueve09 -> nueve09 "Consume APIs de cardholders, tarjetas, saldos, movimientos y fondeo" "HTTPS/REST + API Key/Bearer + cifrado según API"
		nueve09 -> adaptadorNueve09 "Devuelve respuestas y eventos transaccionales cuando estén disponibles" "HTTPS/API/Webhook por confirmar"
		adaptadorNueve09 -> registroMovimientos "Registra movimientos para control y conciliación"
		adaptadorNueve09 -> colasEventos "Publica eventos y errores de integración"
		adaptadorNueve09 -> auditoriaLogs "Registra solicitud, correlación y resultado sin datos sensibles"
		adaptadorNueve09 -> secretosLlaves "Obtiene credenciales y llaves de Nueve09"
		
		conciliacion -> baseOperativa "Consulta pedidos, pagos y CFDI"
		conciliacion -> registroMovimientos "Consulta movimientos internos"
		conciliacion -> adaptadorNueve09 "Obtiene saldos y movimientos para conciliación"
		conciliacion -> colasEventos "Publica diferencias"
		conciliacion -> auditoriaLogs "Registra resultados"
		
		aclaraciones -> baseOperativa "Gestiona casos"
		aclaraciones -> registroMovimientos "Consulta movimientos"
		aclaraciones -> adaptadorNueve09 "Consulta transacciones y solicita acciones soportadas por el proveedor"
		aclaraciones -> repositorioDocumental "Almacena evidencias"
		aclaraciones -> auditoriaLogs "Registra acciones"
		
		reportes -> baseOperativa "Consulta información operativa y fiscal"
		reportes -> registroMovimientos "Consulta movimientos registrados para reportes"
		reportes -> repositorioDocumental "Genera y almacena evidencias"
		reportes -> auditoriaLogs "Consulta evidencia técnica"
		
		nueve09 -> patrocinadorBin "Opera el programa con BIN propio o patrocinado, por definir" "Esquema contractual por confirmar"
		beneficiario -> comercioRed "Paga con su tarjeta"
		comercioRed -> nueve09 "Solicita autorización de compra"
		nueve09 -> comercioRed "Aprueba o rechaza la compra"
		
		adaptadorTarjetas -> fabricanteTarjetas "Envía órdenes y recibe su estatus si la integración es directa" "API/SFTP"
		
		clientesComponent -> baseOperativa "Lee y escribe expediente"
		clientesComponent -> repositorioDocumental "Gestiona documentación"
		usuariosComponent -> identidadAccesos "Provisiona y revoca accesos"
		usuariosComponent -> baseOperativa "Mantiene perfiles funcionales"
		beneficiariosComponent -> baseOperativa "Gestiona beneficiarios y mapeo con Nueve09"
		beneficiariosComponent -> adaptadorNueve09 "Registra/actualiza cardholder cuando corresponde"
		pedidosComponent -> baseOperativa "Gestiona pedidos y proformas"
		pedidosComponent -> workflowComponent "Solicita validación de transición"
		workflowComponent -> pagos "Habilita el seguimiento del pago del pedido aprobado y consulta su estado antes de la dispersión"
		workflowComponent -> baseOperativa "Registra la autorización final de dispersión del Jefe Administrativo"
		workflowComponent -> colasEventos "Publica cambios de estado"
		auditoriaComponent -> auditoriaLogs "Envía registros funcionales"
		
		deploymentEnvironment "Producción AWS objetivo" {
			deploymentNode "Dispositivos de usuarios" "Navegadores y dispositivos móviles administrados por sus respectivos usuarios." "Web browser / iOS / Android" {
				containerInstance appBeneficiario
			}
			
			deploymentNode "Amazon Web Services" "Cuenta productiva de PROFINSA con ambientes y redes segregados." "AWS" {
				deploymentNode "Capa perimetral" "DNS, distribución, protección y terminación TLS." "Route 53 + CloudFront + AWS WAF + ALB/API Gateway" {
					containerInstance portalEmpresarial
					containerInstance portalOperacion
					containerInstance capaEntrada
				}
				
				deploymentNode "Identidad" "Identidad de clientes y personal interno." "Amazon Cognito + IAM Identity Center" {
					containerInstance identidadAccesos
				}
				
				deploymentNode "Cómputo privado" "Servicios y workers sin exposición pública directa, distribuidos en al menos dos zonas de disponibilidad." "Amazon ECS Fargate" {
					containerInstance coreNegocio
					containerInstance pagos
					containerInstance facturacion
					containerInstance dispersiones
					containerInstance tarjetas
					containerInstance conciliacion
					containerInstance aclaraciones
					containerInstance reportes
					containerInstance adaptadorNueve09
					containerInstance notificaciones
					containerInstance adaptadorTarjetas
				}
				
				deploymentNode "Integración y mensajería" "Servicios administrados para colas y eventos." "Amazon SQS + EventBridge" {
					containerInstance colasEventos
				}
				
				deploymentNode "Datos privados Multi-AZ" "Persistencia operativa, movimientos y caché sin acceso público." "Amazon RDS PostgreSQL + ElastiCache for Redis" {
					containerInstance baseOperativa
					containerInstance registroMovimientos
					containerInstance cache
				}
				
				deploymentNode "Documentos" "Almacenamiento cifrado, versionado y con políticas de retención." "Amazon S3 + KMS" {
					containerInstance repositorioDocumental
				}
				
				deploymentNode "Seguridad y operación" "Observabilidad, auditoría, postura de seguridad y secretos." "CloudWatch + CloudTrail + AWS Config + GuardDuty + Security Hub + Secrets Manager + KMS" {
					containerInstance auditoriaLogs
					containerInstance secretosLlaves
				}
			}
		}
	}
	
	views {
		systemContext plataformaProfinsa "C4-Nivel-1-Contexto" {
			description "Contexto del emisor. Procesador y esquema BIN por definir. Red y proveedor de notificaciones por confirmar."
			include *
			include banco
			include comercioRed
			include patrocinadorBin
			include sat

			!script groovy {
				import com.structurizr.view.Dimensions
				import com.structurizr.view.Routing
				import com.structurizr.view.Vertex

				def ids = context.dslParser.identifiersRegister
				// Flujo interno de izquierda a derecha. Clientes a la izquierda e integraciones a la derecha.
				def posiciones = [
					auxiliarVales:       [900, 250],
					contabilidad:       [1490, 250],
					jefeAdministrativo: [2080, 250],
					tiSeguridad:        [2670, 250],
					sat:                [3290, 300],
					banco:              [250, 400],
					empresaCliente:     [150, 1080],
					beneficiario:       [150, 2080],
					atencionProfinsa:   [760, 1580],
					plataformaProfinsa: [1680, 1370],
					proveedorAvisos:    [250, 2840],
					pac:                [1720, 2350],
					nueve09:            [2750, 1370],
					fabricanteTarjetas: [2750, 2010],
					patrocinadorBin:    [2750, 780],
					comercioRed:        [3500, 1370]
				]
				posiciones.each { nombre, punto ->
					def elemento = view.getElementView(ids.getElement(nombre))
					elemento.x = punto[0]
					elemento.y = punto[1]
				};

				// Separa las flechas de ida y vuelta y desvía las líneas que cruzarían otros elementos.
				def recorridos = [
					(['contabilidad', 'banco']):               [[1690, 120], [475, 120]],
					(['beneficiario', 'plataformaProfinsa']):   [[1180, 2140]],
					(['beneficiario', 'comercioRed']):         [[90, 2450], [90, 3280], [4030, 3280], [4030, 1750]],
					(['plataformaProfinsa', 'proveedorAvisos']): [[1470, 2075], [1050, 2660]],
					(['plataformaProfinsa', 'nueve09']):       [[2260, 1450], [2530, 1450]],
					(['nueve09', 'plataformaProfinsa']):       [[2530, 1600], [2260, 1600]],
					(['comercioRed', 'nueve09']):               [[3410, 1440], [3310, 1440]],
					(['nueve09', 'comercioRed']):               [[3310, 1600], [3410, 1600]]
				]
				view.relationships.each { relacion ->
					def origen = ids.findIdentifier(relacion.relationship.source)
					def destino = ids.findIdentifier(relacion.relationship.destination)
					relacion.routing = Routing.Direct
					def puntos = recorridos[[origen, destino]]
					if (puntos) relacion.vertices = puntos.collect { x, y -> new Vertex(x, y) }
				};
				view.setDimensions(new Dimensions(4170, 3430))
				view.setMergeFromRemote(false)
			}
		}
		
		container plataformaProfinsa "C4-Nivel-2-Contenedores-Nueve09" {
			description "Contenedores de la arquitectura objetivo. La integración ilustrada con las API de Nueve09 depende de la selección del procesador."
			include *
			autolayout lr
		}
		
		component coreNegocio "C4-Nivel-3-Core-Negocio" {
			include *
			autolayout lr
		}
		
		deployment plataformaProfinsa "Producción AWS objetivo" "C4-Despliegue-Produccion-AWS" {
			description "Topología objetivo de producción. No representa el ambiente económico actual de demostración en una sola EC2."
			include *
			autolayout lr
		}
		
		styles {
			element "Element" {
				shape RoundedBox
				background #F5F5F5
				color #1F2937
				stroke #6B7280
				fontSize 22
			}
			element "Person" {
				shape Person
				background #0B4F6C
				color #FFFFFF
			}
			element "Cliente" {
				background #11698E
				color #FFFFFF
			}
			element "Beneficiario" {
				background #1A759F
				color #FFFFFF
			}
			element "Profinsa" {
				background #184E77
				color #FFFFFF
			}
			element "Software System" {
				background #2E6F95
				color #FFFFFF
			}
			element "Container" {
				background #BFD7EA
				color #102A43
			}
			element "Component" {
				background #E6F2F8
				color #102A43
			}
			element "Web" {
				shape WebBrowser
			}
			element "Mobile" {
				shape MobileDevicePortrait
			}
			element "API" {
				shape Hexagon
				background #89C2D9
			}
			element "Core" {
				background #61A5C2
				color #FFFFFF
			}
			element "Tax" {
				background #2A9D8F
				color #FFFFFF
			}
			element "Integration" {
				background #A9D6E5
				color #102A43
			}
			element "Messaging" {
				shape Pipe
				background #A9D6E5
			}
			element "Database" {
				shape Cylinder
				background #D9EAF2
				color #102A43
			}
			element "Movimientos" {
				background #99D98C
				color #163A1B
			}
			element "Storage" {
				shape Folder
				background #D9EAF2
			}
			element "Security" {
				background #F4A261
				color #3D240B
			}
			element "Reporting" {
				background #E9C46A
				color #3D3106
			}
			element "External" {
				background #6B7280
				color #FFFFFF
			}
			element "Processor" {
				width 450
				height 260
				background #7B2CBF
				color #FFFFFF
			}
			element "Nueve09" {
				background #6A1B9A
				color #FFFFFF
			}
			element "BIN" {
				background #4A148C
				color #FFFFFF
			}
			element "Commerce" {
				background #BC6C25
				color #FFFFFF
			}
			element "TaxProvider" {
				background #2A9D8F
				color #FFFFFF
			}
			element "Bank" {
				background #386641
				color #FFFFFF
			}
			element "Supplier" {
				background #606C38
				color #FFFFFF
			}
			element "Authority" {
				background #9B2226
				color #FFFFFF
			}
			element "Planned" {
				opacity 55
				stroke #9CA3AF
			}
			element "PendingContract" {
				background #7F1D1D
				color #FFFFFF
				stroke #FCA5A5
			}
			relationship "Relationship" {
				color #5B6770
				thickness 2
				routing Orthogonal
				fontSize 18
			}
		}
		theme default
	}
	
	configuration {
		scope softwaresystem
	}
}
